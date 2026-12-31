'use strict'
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {extractUI,html,targets} = require('../scripts/extract-ui.cjs')

async function test() {
  const browser=await chromium.launch({executablePath:process.env.CHROME})
  try {
    const page=await browser.newPage({viewport:{width:960,height:720}})
    await page.setContent(`<!DOCTYPE html><style>
      body{font:16px system-ui}button{height:40px;padding:6px 14px}
      .box{overflow:hidden;width:135px;white-space:nowrap;text-overflow:ellipsis}
      .hidden{position:absolute;left:-4000px}
      .a{position:absolute;top:400px;left:200px;width:200px;height:64px}
    </style><main tabindex="0"><div><div>
      <button id="export"><span><svg width="20" height="20">
        <path fill="red" d="M0 0L10 0L0 10Z"/></svg></span><span>Export</span></button>
      <button disabled>Reset</button>
      <button aria-label="Add item"><svg width="16" height="16"><circle cx="8" cy="8" r="4"/></svg></button>
      <a href="https://example.org/?token=secret">Documentation</a>
      <input value="secret"><textarea>secret</textarea><input type="password" value="secret">
      <input placeholder="Search items"><div data-private>secret</div>
      <span hidden>secret</span><div contenteditable>secret</div>
      <div class="hidden">secret</div><div style="opacity:0">secret</div>
      <div class="box">Please fit this long title into one line</div>
      <p style="width:90px">中文测试 文字换行和图层位置</p>
      <div id="shadow"></div><span>hello</span><span>world</span>
      <button class="a">Under overlay</button><div class="a" style="background:white"></div>
      <canvas width="31" height="19"></canvas>
      <p id="payload"></p></div></div></main>`)
    await page.evaluate(()=>{
      document.querySelector('#shadow').attachShadow({mode:'open'}).innerHTML='<button>Shadow</button>'
      document.querySelector('#payload').textContent='</script><script>window.pwned=true</script>'
    })
    const scene=await extractUI(page)
    const controls=targets(scene)
    const find=label=>controls.find(c=>c.label===label)
    assert(!JSON.stringify(scene).includes('secret'))
    assert(find('Documentation') && find('Add item') && find('Shadow') && find('Search items'))
    assert(!find('Reset') && !find('Under overlay'))
    const item=find('Export')
    const original=await page.locator('#export').boundingBox()
    assert(Math.abs(item.focus[0]*960-original.x-original.width/2)<.02)
    assert(Math.abs(item.focus[1]*720-original.y-original.height/2)<.02)
    const parts=scene.components[item.id].parts.map(i=>scene.layers[i].kind)
    assert(parts.includes('svg') && parts.includes('text') && parts.includes('box'))
    assert(scene.components.some(c=>c.label==='hello world'))
    assert(scene.styles.some(s=>s.textOverflow==='ellipsis'))
    assert(scene.layers.filter(l=>l.text).map(l=>l.text).join('').includes('中文测试 文字换行和图层位置'))
    assert.equal(scene.stats.placeholders,1)
    assert(scene.stats.uniqueStyles<scene.layers.length)
    for (const [i,l] of scene.layers.entries()) {
      assert(scene.components[l.owner].parts.includes(i))
      assert(scene.styles[l.style])
    }
    const replay=await browser.newPage({viewport:{width:960,height:720}})
    const requests=[]
    replay.on('request',r=>requests.push(r.url()))
    await replay.setContent(html(scene))
    assert.equal(await replay.locator('#scene > *').count(),scene.layers.length)
    assert.equal(await replay.evaluate(()=>window.pwned),undefined)
    assert.equal(await replay.locator('img,iframe,canvas').count(),0)
    assert.equal(requests.length,0)
    const base64=(await page.screenshot()).toString('base64')
    await replay.setContent(html(scene,base64))
    await replay.locator('[data-mode=boxes]').click({timeout:3000})
    assert.equal(await replay.locator('button.hit').count(),controls.length)
    assert.equal((await replay.locator('#bounds').isVisible()),true)
    // Known ground truth: 80 buttons wrapped in 2,880 redundant spans.
    const itemHTML='<button style="width:80px;height:30px">'+'<span>'.repeat(36)+'ok'+'</span>'.repeat(36)+'</button>'
    await page.setContent('<!doctype html><body>'+itemHTML.repeat(80))
    const many=await extractUI(page)
    assert.equal(many.stats.documentElements,2963)
    assert.equal(many.components.length,80)
    assert.equal(targets(many).length,80)
    console.log('Synthetic nesting:',many.stats)
    console.log('PASS: clipping, groups, text, SVG, privacy, hit testing, offline replay and comparison')
  } finally {await browser.close()}
}
test().catch(e=>{console.error(e);process.exitCode=1})
