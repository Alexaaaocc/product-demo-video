// Optional Playwright adapter for an already open, authorized page.
// The caller controls navigation, sign-in, the specific UI action and its completion check.
const fs = require('node:fs/promises')
const path = require('node:path')

async function captureClick(page, folder, title, locator, waitForResult, position) {
  if (!title || !title.trim() || typeof waitForResult !== 'function')
    throw Error('Supply a title and a result check')
  await locator.click({ trial: true, position })
  const view = page.viewportSize()
  const rect = await locator.boundingBox()
  if (!view || !rect) throw Error('Use a fixed viewport and a visible target')
  if (position && !(position.x>=0 && position.x<rect.width && position.y>=0 && position.y<rect.height))
    throw Error('Target outside element')
  const x = (rect.x + (position?.x ?? rect.width / 2)) / view.width
  const y = (rect.y + (position?.y ?? rect.height / 2)) / view.height
  if (!(x >= 0 && x <= 1 && y >= 0 && y <= 1)) throw Error('Target outside viewport')
  await fs.mkdir(folder, {recursive:true})
  const shotFile = path.join(folder, 'shots.json')
  let cfg
  try {
    cfg = JSON.parse(await fs.readFile(shotFile, 'utf8'))
  } catch (err) {
    if (err.code !== 'ENOENT') throw err
    cfg = {width:1920, fps:60, scenes:[]}
  }
  if (cfg.scenes.length >= 60) throw Error('Maximum 60 shots')
  const n = String(cfg.scenes.length+1).padStart(2,'0')
  const image = n+'-before.png', after = n+'-after.png'
  const snap = async name => {
    const buffer = await page.screenshot({animations:'disabled', scale:'css'})
    await fs.writeFile(path.join(folder,name), buffer, {flag:'wx'})
    return buffer
  }
  // Reserve both names before acting. A failed capture must never silently repeat a click.
  try {
    await fs.access(path.join(folder, after))
    throw Error('Result already exists. Use a fresh folder.')
  } catch (err) {
    if (err.code !== 'ENOENT') throw err
  }
  const before = await snap(image)
  await locator.click({position})
  await waitForResult()
  const result = await snap(after)
  if (before.equals(result)) throw Error('No visible change. Inspect the captures before retrying.')
  cfg.scenes.push({title, image, after, focus:[x,y], click:.48, seconds:2.8, zoom:1.55})
  const tmp = shotFile+'.tmp'
  await fs.writeFile(tmp, JSON.stringify(cfg,null,2)+'\n', {flag:'wx'})
  await fs.rename(tmp, shotFile)
}
module.exports = {captureClick}
