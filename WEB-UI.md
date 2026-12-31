# Web UI extraction (optional advanced route)

> **Default workflow**: Ask the user for 1–3 reference screenshots and the desired operation flow, then reconstruct a simplified, distraction-free UI directly in Swift (see [SKILL.md](SKILL.md)). Use this Node.js/Playwright route only when you already have a local Playwright session or the user supplies a `ui.json` file to render specific real components.

Extract one authorized, settled viewport at a time. Output is a **static scene** made of boxes, text runs and SVG geometry. No screenshot is needed to render it. This does not recover React components, business logic or any state the page has not shown.

## Run

Use Node.js 20+ and Playwright. From a local checkout, install the optional browser dependency once. Skip the browser download if you already set `CHROME` to your Chrome executable.

```sh
npm install --no-save --package-lock=false playwright
npx playwright install chromium
node scripts/extract-ui.cjs https://github.com/Alexaaaocc/product-demo-video output/repo --wait main --settle 3000 --compare
```

Choose a new output folder for each run. Check the visible result before using it. A cookie notice, an error message with HTTP status 200 or a loading skeleton is still a valid DOM. Use `--wait 'selector'` for a specific visible element and `--settle 1500` to wait an extra 1.5 seconds. Defaults are 1440 × 960 CSS pixels and 1200 ms. For narrow layouts add `--width 390 --height 844`. This changes viewport size only.

| File | Use |
| --- | --- |
| `targets.json` | Read first. Includes control IDs, labels, rectangles and normalized center points that pass a viewport hit test. Disabled or obscured controls are excluded. |
| `ui.json` | Full editable scene, deduplicated CSS styles, layer order, counts and warnings. |
| `rebuild.html` | Offline code reconstruction. No remote page scripts, screenshot background or live actions. |
| `compare.html` | Only with `--compare`. Slide between original and reconstruction. Select 交互目标 to inspect control IDs and source rectangles. |
| `original.png`, `rebuilt.png` | Optional QA images, captured at the same viewport. Never use these as the scene background for code reconstruction. |

## Work with an existing page

The CLI opens a fresh context and only navigates. If you have an authorized Playwright page, use the functions below in the caller's async function. Capture separate states before and after an approved action, waiting for the real result. Do not repeat a submission for a better take.

```js
const {extractUI, targets, html} = require('./scripts/extract-ui.cjs')
const scene = await extractUI(page)
const choices = targets(scene).filter(c => c.label === 'Code')
console.table(choices) // A navigation tab and a dropdown can share a name.
const rebuilt = html(scene)
```

IDs are local to one capture. Match states using type, visible text, geometry and surrounding controls. Do not use an ID or guessed label as authorization to click. Some icons have no label. Inspect these manually. Only re-render trusted local scene objects.

## Adapt a component

- `components[id].parts` lists indices into `layers`. A button may own a background, label and SVG. A layer's `owner` points back to the component. `parent` refers to a surrounding surface when available.
- `box` and optional `clip` are absolute [x, y, width, height] in CSS pixels from the viewport's upper left. `style` is an index into `styles`. Duplicate a shared style before editing one item. To move a control, translate all its layers and the target together.
- `focus` is normalized to the viewport. For a full 1920 × 1080 scene with aspect fit, scale by `min(1920 / width, 1080 / height)` and add the centering offsets. For a title or pointer, apply the same transform to the source rectangle. Check the result at the actual delivery size.
- Use real state changes as evidence for motion. Keep the pointer and camera moving across related states. To render `ui.json` components or layers natively in Swift on the 1920 × 1080 canvas, compile with [core/WebUIScene.swift](core/WebUIScene.swift) (see [tests/verify_web_ui.swift](tests/verify_web_ui.swift)); unsupported `asset` layers are reported explicitly with layer index and reason. The screenshot timeline in TIMELINE.md is a separate format.
- Inspect `stats` before making compression claims. `documentElements` counts the whole light DOM. `inView` counts intersecting elements visited after pruning, including open shadow content but excluding SVG descendants. `components` counts visual groups, including separate text and surfaces. `parts` counts actual paint layers. Offscreen filtering is not component merging.

## Limits and privacy

The extractor skips password fields, editable subtrees, elements marked `data-private` and form values. Visible labels, accessibility names and clipped text may still contain confidential data. **Comparison screenshots include everything on screen**, including excluded fields. Use cleared demo data and review files locally before sharing. Never publish a capture folder by default.

Images, canvases, video and frames get placeholders. Supply approved assets separately. External backgrounds, closed shadow roots, complex SVG, transforms, stacking order, custom fonts and pseudo-elements may differ. The CLI does not scroll, execute actions, recover application source or guarantee visibility of every element. Inspect a second capture if content is still changing.

Run `node tests/extract-ui.cjs` for local checks covering nested controls, hidden and disabled elements, clipping, SVG, open shadow content, CJK lines, offline reconstruction and the comparison controls.
