#!/usr/bin/env node
// First-party viewport to editable UI layers. Playwright is needed only by the CLI.
'use strict'
const fs = require('node:fs/promises')
const path = require('node:path')
const {parseArgs} = require('node:util')

// Passed as a single function so it also works with an existing Playwright page.
function collectUI() {
  const width = innerWidth, height = innerHeight
  const viewport = [0, 0, width, height]
  const styles = [], styleIDs = new Map(), components = [], layers = []
  const seen = new Set(), warnings = new Set()
  const stats = {documentElements: document.querySelectorAll('*').length,
    visited:0, inView:0, hiddenRoots:0, outside:0, wrappers:0, grouped:0,
    svgParts:0, textNodes:0, textRuns:0, privateRoots:0, placeholders:0}
  const round = n => Math.round(n * 100) / 100
  const rect = r => [r.x, r.y, r.width, r.height].map(round)
  const clean = str => str.replace(/\s+/gu,' ').trim()
  const visible = color => !!color && color !== 'transparent' && !/rgba\(.*?, 0\)$/.test(color)
  function intersect(a,b) {
    const x = Math.max(a[0], b[0]), y = Math.max(a[1], b[1])
    const w = Math.min(a[0]+a[2], b[0]+b[2]) - x
    const h = Math.min(a[1]+a[3], b[1]+b[3]) - y
    return w > 0 && h > 0 ? [x,y,w,h].map(round) : null
  }
  function styleID(style) {
    const key = JSON.stringify(style)
    if (!styleIDs.has(key)) {
      styleIDs.set(key, styles.length)
      styles.push(style)
    }
    return styleIDs.get(key)
  }
  const roles = new Set(('button link tab textbox combobox searchbox checkbox radio switch slider '+
    'menuitem option listbox progressbar treeitem').split(' '))
  function role(el) {
    const value = el.getAttribute('role')
    if (roles.has(value)) return value
    const tag = el.localName
    if (tag === 'input') return ({checkbox:'checkbox',radio:'radio',range:'slider',search:'searchbox',
      submit:'button',button:'button'})[el.type] || 'textbox'
    if (tag === 'a' && el.hasAttribute('href')) return 'link'
    if (/^h[1-6]$/.test(tag)) return 'heading'
    return ({button:'button',textarea:'textbox',select:'combobox',summary:'button',
      label:'label', img:'image', svg:'icon',video:'video',canvas:'canvas',iframe:'frame'})[tag]
      || (el.tabIndex >= 0 && getComputedStyle(el).cursor === 'pointer' ? 'control' : '')
  }
  function group(type, box, el, parent, hit) {
    const id = components.length
    const node = {id,type,box,parts:[]}
    if (parent && parent.type === 'surface') node.parent = parent.id
    if (type === 'text') {
      const prev=components.at(-1)
      if (prev?.type === 'text' && prev.parent===node.parent && prev.parts.length) {
        const [x,y,w,h]=prev.box, gap=box[0]-x-w
        if (Math.abs(y-box[1])<1 && Math.abs(h-box[3])<1 && gap>=-0.2 && gap<=3) {
          prev.box[2]=round(box[0]+box[2]-x)
          return prev
        }
      }
    }
    if (roles.has(type) || type === 'control') {
      const label=el.getAttribute('aria-label')
      if (label && !el.matches('input,textarea,select')) node.label=clean(label).slice(0,120)
      const [x,y,w,h] = hit
      const point = [round(x+w/2),round(y+h/2)]
      const top = el.getRootNode().elementFromPoint(...point)
      if (top && el.contains(top)) node.target = point
      else node.obscured = true
      if (el.matches(':disabled,[aria-disabled=true]')) node.disabled = true
      if (el.hasAttribute('aria-expanded')) node.expanded = el.getAttribute('aria-expanded') === 'true'
    }
    components.push(node)
    return node
  }
  function add(owner, kind, box, clip, style, extra={}) {
    const part = {owner:owner.id,kind,box,style:styleID(style),...extra}
    if (clip !== viewport) part.clip = clip
    owner.parts.push(layers.length)
    layers.push(part)
    return part
  }
  function boxStyle(s, opacity) {
    const css = {}
    if (visible(s.backgroundColor)) css.backgroundColor = s.backgroundColor
    if (s.backgroundImage !== 'none') {
      if (/^(linear|radial|conic)-gradient\(/.test(s.backgroundImage) && !/url|image-set/i.test(s.backgroundImage))
        css.backgroundImage = s.backgroundImage
      else warnings.add('External backgrounds omitted')
    }
    for (const edge of ['Top','Right','Bottom','Left']) {
      const key = 'border'+edge
      if (parseFloat(s[key+'Width']) && visible(s[key+'Color'])) css[key] = s[key]
    }
    if (s.boxShadow !== 'none') css.boxShadow = s.boxShadow
    if (!Object.keys(css).length) return null
    if (s.borderRadius !== '0px') css.borderRadius = s.borderRadius
    if (opacity < 1) css.opacity = opacity
    return css
  }
  // Range geometry preserves line breaks and inline links without the page's layout engine.
  function textNode(node, el, s, state) {
    const raw = node.data
    if (!clean(raw) || !visible(s.color) || !parseFloat(s.fontSize)) return
    const range = document.createRange()
    range.selectNodeContents(node)
    const boxes = [...range.getClientRects()].filter(b => b.width && b.height)
    if (!boxes.some(r=>intersect(rect(r),state.clip))) return
    stats.textNodes++
    const css = {fontFamily:s.fontFamily,fontSize:s.fontSize,fontWeight:s.fontWeight,
      color:s.color,letterSpacing:s.letterSpacing,fontStyle:s.fontStyle,
      textTransform:s.textTransform,textDecoration:s.textDecoration,opacity:state.opacity}
    let owner = state.owner
    function emit(str, r) {
      const box = rect(r), shown = intersect(box,state.clip)
      if (!shown || !clean(str)) return
      if (!owner || owner.type === 'surface') {
        owner = group('text',box,el,state.owner)
      } else if (owner.type === 'text') {
        const [x,y,w,h] = owner.box, left = Math.min(x,box[0]), top = Math.min(y,box[1])
        owner.box = [left,top,Math.max(x+w,box[0]+box[2])-left,Math.max(y+h,box[1]+box[3])-top].map(round)
      }
      const text = s.whiteSpace.startsWith('pre') ? str : str.replace(/\s+/gu,' ')
      add(owner,'text',box,state.clip,css,{text})
      stats.textRuns++
    }
    const full=range.getBoundingClientRect()
    if (boxes.length === 1 || (state.ellipsis && boxes.every(r=>Math.abs(r.y-full.y)<1))) {
      const box=full
      const value = s.whiteSpace.startsWith('pre') ? raw : raw.replace(/\s+/gu,' ')
      const trimmed = value.trim()
      const available = state.clip[0]+state.clip[2]-box.left
      if (state.ellipsis && available > 0 && available+1 < box.width) {
        const line=rect(box)
        line[2]=round(available)
        if (!owner || owner.type==='surface') owner=group('text',line,el,state.owner)
        add(owner,'text',line,state.clip,{...css,overflow:'hidden',textOverflow:'ellipsis'},{text:trimmed})
        stats.textRuns++
        return
      }
      // Collapsed leading whitespace often has zero width in a normal block.
      if (value.startsWith(' ') && !s.whiteSpace.startsWith('pre')) {
        range.setEnd(node,1)
        if (!range.getBoundingClientRect().width) return emit(value.trimStart(),box)
      }
      return emit(value,box)
    }
    if (raw.length > 12000) {
      warnings.add('Long text block truncated')
    }
    let from = 0, last = null
    function flush(end) {
      if (end <= from) return
      range.setStart(node,from)
      range.setEnd(node,end)
      emit(raw.slice(from,end),range.getBoundingClientRect())
      from = end
    }
    for (let i=0;i<Math.min(raw.length,12000);) {
      const next = i+(raw.codePointAt(i)>65535 ? 2 : 1)
      range.setStart(node,i)
      range.setEnd(node,next)
      const b = range.getBoundingClientRect()
      if (b.height && last && Math.abs(last.top-b.top)>1) flush(i)
      if (b.height) last = b
      i = next
    }
    flush(Math.min(raw.length,12000))
  }
  // Keep geometry only. Never copy active SVG markup, embedded pages or resource URLs.
  function vectors(el, box) {
    const shapes = []
    const tags = 'path,circle,ellipse,line,rect,polyline,polygon'
    for (const p of el.querySelectorAll(tags)) {
      if (p.closest('defs,mask,clipPath,symbol,foreignObject')) continue
      const s = getComputedStyle(p), m = p.getScreenCTM()
      if (!m || s.display === 'none' || s.visibility === 'hidden' || !+s.opacity) continue
      const attrs = {}
      for (const key of 'd cx cy x y r rx ry width height x1 x2 y1 y2 points'.split(' ')) {
        if (p.hasAttribute(key)) attrs[key] = p.getAttribute(key)
      }
      for (const key of 'fill stroke stroke-width fill-rule stroke-linecap stroke-linejoin opacity fill-opacity stroke-opacity'.split(' ')) {
        const v = s.getPropertyValue(key)
        if (!/url\(/i.test(v)) attrs[key] = v
      }
      attrs.transform = 'matrix('+[m.a,m.b,m.c,m.d,m.e-box[0],m.f-box[1]].join(' ')+')'
      shapes.push({tag:p.localName,attrs})
    }
    if (el.querySelector('use,mask,clipPath,text,linearGradient,radialGradient'))
      warnings.add('Complex SVG features need review')
    return shapes
  }
  function walk(el, parent) {
    if (seen.has(el)) return
    seen.add(el)
    stats.visited++
    const tag = el.localName
    if (['script','style','template','noscript','meta','link','source','title'].includes(tag)) return
    if (el.matches('[data-private],[contenteditable]:not([contenteditable=false]),input[type=password]')) {
      stats.privateRoots++
      return
    }
    const s = getComputedStyle(el)
    const opacity = parent.opacity * Number(s.opacity)
    if (s.display === 'none' || s.contentVisibility === 'hidden' || !opacity) {
      stats.hiddenRoots++
      return
    }
    const box = rect(el.getBoundingClientRect())
    const clip = s.position === 'fixed' ? viewport : parent.clip
    const hit = intersect(clip,box)
    if (box[2]<=1 && box[3]<=1 && s.overflow==='hidden' && s.position==='absolute') {
      stats.hiddenRoots++
      return
    }
    const active = hit && s.visibility === 'visible' && box[2] >= 1 && box[3] >= 1 &&
      !/rect\(0px, 0px, 0px, 0px\)|inset\(50%\)/.test(s.clip+' '+s.clipPath)
    let owner = parent.owner
    const opaque = ['svg','video','img','iframe','canvas','select','textarea','input'].includes(tag)
    if (active) {
      stats.inView++
      const type = role(el)
      const css = boxStyle(s,opacity)
      const nested = owner && owner.type !== 'surface'
      if (type && (!nested || roles.has(type))) owner = group(type,box,el,owner,hit)
      else if (css && owner?.type==='surface' && box.every((v,i)=>v===owner.box[i])) stats.grouped++
      else if (css && !nested) owner = group('surface',box,el,owner)
      else if (nested) stats.grouped++
      else stats.wrappers++
      if (css) add(owner,'box',box,clip,css)
      // Do not read form values. A placeholder is static UI copy.
      if (/^(input|textarea)$/.test(tag) && el.matches(':placeholder-shown') && el.placeholder) {
        const ph = getComputedStyle(el,'::placeholder')
        const dx = parseFloat(s.paddingLeft)+parseFloat(s.borderLeftWidth)
        add(owner,'text',[round(box[0]+dx),box[1],Math.max(1,box[2]-dx),box[3]],clip,
          {fontFamily:s.fontFamily,fontSize:s.fontSize,fontWeight:s.fontWeight,
           color:ph.color,opacity:opacity*Number(ph.opacity),overflow:'hidden'},{text:el.placeholder})
      }
      if (tag === 'svg') {
        stats.svgParts += el.querySelectorAll('*').length
        const shapes = vectors(el,box)
        if (shapes.length) add(owner,'svg',box,clip,{opacity},{shapes})
        else warnings.add('Unresolved SVG')
      } else if (['img','iframe','canvas','video'].includes(tag)) {
        add(owner,'asset',box,clip,{borderRadius:s.borderRadius},{assetType:tag})
        stats.placeholders++
      }
      if (s.transform !== 'none' && !s.transform.startsWith('matrix(1, 0, 0, 1,'))
        warnings.add('Transformed content uses axis-aligned bounds')
      for (const pseudo of ['::before','::after']) {
        const decoration = getComputedStyle(el,pseudo)
        if (['none','normal'].includes(decoration.content) || decoration.display==='none') continue
        const css = boxStyle(decoration, opacity*Number(decoration.opacity))
        const [left,top,w,h] = ['left','top','width','height'].map(k=>parseFloat(decoration[k]))
        if (owner && css && decoration.position==='absolute' && s.position!=='static' &&
            decoration.transform==='none' && [left,top,w,h].every(Number.isFinite)) {
          add(owner,'box',[box[0]+left,box[1]+top,w,h].map(round),clip,css)
        } else if (css || decoration.content!=='""') warnings.add('Pseudo-elements need review')
      }
    } else stats.outside++
    if (opaque) return
    let inner = clip
    if (s.display !== 'contents' && (s.overflowX !== 'visible' || s.overflowY !== 'visible')) {
      inner = hit
      if (!inner) return
    }
    const state = {owner,clip:inner,opacity,ellipsis:parent.ellipsis || s.textOverflow==='ellipsis'}
    let children = el.shadowRoot ? el.shadowRoot.childNodes : el.childNodes
    if (tag === 'slot' && el.assignedNodes().length) children = el.assignedNodes({flatten:true})
    for (const node of children) {
      if (node.nodeType === 1) walk(node,state)
      else if (node.nodeType === 3 && s.visibility === 'visible' &&
        (active || s.display === 'contents' || (box[2]>1 && box[3]>1 && !/inset\(50%\)/.test(s.clipPath))))
        textNode(node,el,s,state)
    }

  }
  walk(document.body,{clip:viewport,opacity:1,owner:null})
  // Remove structural headings whose only content is a separate link.
  const ids = new Map()
  const kept = components.filter(c=>c.parts.length || c.target || c.obscured)
  components.length=0
  for (const c of kept) {
    ids.set(c.id,components.length)
    c.id=components.length
    if (c.parent !== undefined) c.parent=ids.get(c.parent)
    for (const i of c.parts) layers[i].owner=c.id
    components.push(c)
  }
  for (const c of components) {
    const title = clean(c.parts.map(i=>layers[i].text || '').join(' '))
    if (title && !c.label) c.label = title.slice(0,120)
  }
  if (stats.placeholders) warnings.add('Media replaced with placeholders')
  const root = getComputedStyle(document.documentElement)
  const body = getComputedStyle(document.body)
  const background = [root,body].find(s=>visible(s.backgroundColor))?.backgroundColor || 'white'
  stats.components = components.length
  stats.controls = components.filter(c=>c.target || c.obscured).length
  stats.visibleTargets = components.filter(c=>c.target && !c.disabled).length
  stats.parts = layers.length
  stats.uniqueStyles = styles.length
  return {version:1,width,height,background,stats,warnings:[...warnings],components,styles,layers}
}

// No markup from the original page is inserted. The renderer works without the network.
function paintUI(scene, root) {
  const px = n => n+'px'
  const fit = (el,[x,y,w,h])=>Object.assign(el.style,{
    position:'absolute',boxSizing:'border-box',left:px(x),top:px(y),width:px(w),height:px(h)})
  const ns = 'http://www.w3.org/2000/svg'
  Object.assign(root.style,{width:px(scene.width),height:px(scene.height),
    position:'relative',overflow:'hidden',background:scene.background})
  for (const part of scene.layers) {
    const vector = part.kind === 'svg'
    const el = vector ? document.createElementNS(ns,'svg') : document.createElement('div')
    fit(el,part.box)
    el.dataset.owner = part.owner
    Object.assign(el.style,scene.styles[part.style])
    if (part.clip) {
      const [x,y,w,h] = part.box, [l,t,cw,ch] = part.clip
      const inset = [t-y,x+w-l-cw,y+h-t-ch,l-x].map(n=>px(Math.max(n,0)))
      el.style.clipPath = 'inset('+inset.join(' ')+')'
    }
    if (part.kind === 'text') {
      el.textContent = part.text
      el.style.whiteSpace = 'pre'
      el.style.lineHeight = px(part.box[3])
    } else if (part.kind === 'asset') {
      el.style.background = 'repeating-linear-gradient(135deg,#e1e5ef 0 5px,#edf0f7 5px 10px)'
    } else if (vector) {
      for (const shape of part.shapes) {
        const svg = document.createElementNS(ns,shape.tag)
        for (const [key,value] of Object.entries(shape.attrs)) svg.setAttribute(key,value)
        el.append(svg)
      }
    }
    root.append(el)
  }
}

// The screenshot belongs solely to the comparison view.
function inspectUI(scene) {
  const $ = id=>document.getElementById(id)
  const canvas = $('scene'), stage = $('stage'), before = $('before')
  const bounds = $('bounds'), info = $('info')
  let mode = 'split'
  function size() {
    const scale = stage.clientWidth/scene.width
    canvas.style.transform='scale('+scale+')'
    stage.style.height=scene.height*scale+'px'
  }
  function split() {
    const v = mode==='original'?100:mode==='split'?Number($('slider').value):0
    before.style.clipPath='inset(0 '+(100-v)+'% 0 0)'
    $('divider').style.left=v+'%'
    $('divider').hidden=mode!=='split'
    $('slider').disabled=mode!=='split'
  }
  function choose(next) {
    mode=next
    for (const b of document.querySelectorAll('[data-mode]')) b.setAttribute('aria-pressed',b.dataset.mode===mode)
    bounds.hidden=mode!=='boxes'
    split()
  }
  for (const b of document.querySelectorAll('[data-mode]')) b.onclick=()=>choose(b.dataset.mode)
  $('slider').oninput=split
  const label=c=>'#'+c.id+'  '+c.type+'  ·  '+(c.label||'')+'  ['+c.box.join(', ')+']'
  for (const c of scene.components) {
    if (!c.target || c.disabled) continue
    const [x,y,w,h]=c.box
    const b=document.createElement('button')
    b.className='hit'
    b.title=label(c)
    b.setAttribute('aria-label',b.title)
    Object.assign(b.style,{left:x/scene.width*100+'%',top:y/scene.height*100+'%',
      width:w/scene.width*100+'%',height:h/scene.height*100+'%'})
    b.onmouseenter=b.onfocus=b.onclick=()=>{info.textContent=label(c)}
    bounds.append(b)
  }
  new ResizeObserver(size).observe(stage)
  choose(mode)
  size()
}

function html(scene, reference) {
  const payload = JSON.stringify(scene).replaceAll('<','\\u003c')
  const metrics = scene.stats
  const buttons = [['original','原始页面'],['split','滑动对比'],['render','代码重建'],['boxes','交互目标']]
  const title = reference ? '视口对照 · Web UI Extractor' : 'UI reconstruction'
  const head = `<!doctype html><html lang="zh-CN"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src data:; style-src 'unsafe-inline'; script-src 'nonce-ui-preview'; base-uri 'none'; form-action 'none'">
<title>${title}</title><style>
body {margin:0} #scene {transform-origin:0 0} #scene * {pointer-events:none}
</style>`
  const script = `<script nonce="ui-preview">(()=>{const data=${payload}
;(${paintUI})(data,document.getElementById("scene"))
${reference ? ';('+inspectUI+')(data)' : ''}
})()</script></html>`
  if (!reference) return head+'<div id="scene"></div>'+script
  return head+`<style>
body{background:#f1f3f7;color:#162037;font:15px/1.5 system-ui}
main{margin:0 auto;max-width:1540px;padding:25px 3vw}
header,nav,footer{display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:10px}
h1{font-size:23px;margin:0} small{font-size:13px;color:#54647b}
nav{justify-content:start;margin:15px 0}
button{background:white;border:1px solid #c8d1df;border-radius:7px;color:#172740;padding:7px 14px;cursor:pointer}
button[aria-pressed=true]{background:#183c66;color:white;border-color:#183c66}
input{flex:1;min-width:100px;accent-color:#2563eb}
#stage{position:relative;overflow:hidden;box-shadow:0 5px 20px #14243e14;outline:1px solid #cbd5e1}
#before,#bounds{position:absolute;inset:0;width:100%;height:100%}
#divider{position:absolute;top:0;bottom:0;width:3px;background:#14b8a6;box-shadow:0 0 0 1px #ffffff88}
.hit{position:absolute;outline:1px solid #1674e4;background:#158dff20;border:0;padding:0;border-radius:2px}
.hit:hover,.hit:focus{background:#09c6a14d;outline:2px solid #07886a}
footer{margin-top:12px;font-size:13px}
</style><main><header><h1>网页界面提取　/　重建对照</h1>
<small>${scene.width} × ${scene.height}　·　${metrics.components} 个组件　·　${metrics.uniqueStyles} 种样式</small></header>
<nav>${buttons.map(([key,t])=>'<button data-mode="'+key+'">'+t+'</button>').join('')}
<span>左侧原图</span><input type="range" id="slider" min="0" max="100" value="50" aria-label="对比分界"><span>右侧重建</span></nav>
<div id="stage"><div id="scene"></div><img alt="原始页面" id="before" src="data:image/png;base64,${reference}">
<div id="divider"></div><div id="bounds" hidden></div></div>
<footer><span id="info">选择「交互目标」查看控件编号和坐标</span>
<small>斜纹为未嵌入的媒体，共 ${metrics.placeholders} 处。坐标单位为 CSS 像素。</small></footer></main>`+script
}

async function extractUI(page) {
  await page.evaluate(async()=>{
    await Promise.race([document.fonts.ready,new Promise(r=>setTimeout(r,3000))])
    await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))
  })
  return page.evaluate(collectUI)
}

async function main(args) {
  const {values:v,positionals} = parseArgs({args,allowPositionals:true,options:{
    width:{type:'string',default:'1440'},height:{type:'string',default:'960'},
    wait:{type:'string'},settle:{type:'string',default:'1200'},compare:{type:'boolean'}
  }})
  if (positionals.length!==2) throw Error('Usage: node scripts/extract-ui.cjs URL NEW_FOLDER [--compare] [--width 1440 --height 960 --wait SELECTOR --settle 1200]')
  const url = new URL(positionals[0]), folder = path.resolve(positionals[1])
  if (!['https:','http:'].includes(url.protocol) || url.username || url.password)
    throw Error('Use a public HTTP(S) URL without credentials')
  const width=+v.width, height=+v.height, delay=+v.settle
  if (![width,height].every(n=>Number.isInteger(n)&&n>=240&&n<=4096) ||
    !Number.isInteger(delay)||delay<0||delay>30000) throw Error('Invalid viewport or settle time')
  await fs.mkdir(path.dirname(folder),{recursive:true})
  await fs.mkdir(folder)
  const {chromium} = require('playwright')
  const browser=await chromium.launch({executablePath:process.env.CHROME})
  try {
    const viewport = {width,height}
    const page = await browser.newPage({viewport,deviceScaleFactor:1,reducedMotion:'reduce',
      colorScheme:'light',acceptDownloads:false})
    const response=await page.goto(url.href,{waitUntil:'domcontentloaded',timeout:45000})
    if (!response?.ok()) throw Error('Page returned HTTP '+response?.status())
    if (v.wait) await page.locator(v.wait).first().waitFor({state:'visible',timeout:15000})
    await page.waitForTimeout(delay)
    const scene=await extractUI(page)
    if (!scene.layers.length) throw Error('No visible layers. Check the loaded page.')
    const save=(name,data)=>fs.writeFile(path.join(folder,name),data,{flag:'wx'})
    await save('ui.json',JSON.stringify(scene,null,2)+'\n')
    await save('rebuild.html',html(scene))
    await save('targets.json',JSON.stringify(targets(scene),null,2)+'\n')
    if (v.compare) {
      const original=await page.screenshot()
      await save('original.png',original)
      const replay=await browser.newPage({viewport,deviceScaleFactor:1})
      await replay.setContent(html(scene))
      await replay.evaluate(()=>document.fonts.ready)
      if (await replay.locator('#scene > *').count()!==scene.layers.length) throw Error('Incomplete render')
      await save('rebuilt.png',await replay.screenshot())
      await save('compare.html',html(scene,original.toString('base64')))
    }
    console.log(JSON.stringify({folder,...scene.stats,warnings:scene.warnings},null,2))
  } finally {await browser.close()}
}

// Compact handoff to an agent. Only pass this list until individual layers are needed.
function targets(scene) {
  return scene.components.filter(c=>c.target && !c.disabled).map(c=>({
    id:c.id,type:c.type,label:c.label || '',box:c.box,
    focus:c.target.map((v,i)=>+(v/(i?scene.height:scene.width)).toFixed(5))
  }))
}
module.exports = {collectUI,extractUI,html,targets}
if (require.main === module) main(process.argv.slice(2)).catch(e=>{
  console.error(e.message)
  process.exitCode=1
})
