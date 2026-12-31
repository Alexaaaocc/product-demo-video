# Swift CoreGraphics & AVFoundation Engineering Manual (`GUIDE.md`)

Complete engineering reference for [core/DemoEngine.swift](core/DemoEngine.swift) and the 10 Swift examples in [examples/](examples/).

---

## 1. Coordinate System & Pixel Buffer Pipeline

`DemoEngine.run(...)` provisions an `AVAssetWriter` (`AVVideoProfileLevelH264HighAutoLevel`, `22 Mbps` at `1080p60` or `12 Mbps` at `--720p`) backed by `kCVPixelFormatType_32BGRA` pixel buffers and immediately flips the `CGContext` to a **top-left `(0, 0)` logical `1920×1080` coordinate space**:

```swift
ctx.translateBy(x: 0, y: CGFloat(outH))
ctx.scaleBy(x: scaleFactor, y: -scaleFactor) // scaleFactor = 1.0 (1080p) or 1280/1920 (--720p)
```

- Every layout constant (`CGRect`, `CGPoint`) is authored in `1920×1080` points from top-left.
- Drop shadows in flipped contexts: pass positive `sy` into `cardRR(ctx, rect, radius, fill: ..., sy: 12)` — `DemoEngine` automatically negates `CGSize(width: 0, height: -sy)` so shadows always fall **downward** on screen.
- When drawing raw `CGImage` bitmaps into the top-left context, flip locally around `dstRect`:
  ```swift
  ctx.saveGState()
  ctx.translateBy(x: dst.minX, y: dst.maxY)
  ctx.scaleBy(x: 1, y: -1)
  ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: dst.width, height: dst.height))
  ctx.restoreGState()
  ```

---

## 2. Optical Text Centering (`CTFontGetCapHeight`)

Using `(ascender + descender) / 2` pushes Latin/CJK button labels 2–3px too low because descenders (`g`, `p`, `y`) reserve space below the baseline. `drawOpticalText` aligns the optical midpoint of capital letters directly to `cy`:

```swift
let capH = CTFontGetCapHeight(font)
ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
ctx.textPosition = CGPoint(x: dx, y: cy + capH / 2.0)
CTLineDraw(line, ctx)
```

---

## 3. Unified Offscreen Sheet Compositing (`renderOffscreenSheet`)

Applying `ctx.setAlpha(p)` directly while drawing a card + shadow + inner highlight causes the dark drop shadow to bleed through translucent inner borders during fade-in/out. Always wrap transient overlays in `renderOffscreenSheet`:

```swift
renderOffscreenSheet(ctx, rect: popRect, alpha: popAlpha, ySlide: lerpCG(-10, 0, popAlpha)) { sub, r in
    cardRR(sub, r, 18, fill: rgba(255, 255, 255, 1), border: rgba(203, 213, 225, 1), blur: 28, sy: 12, sa: 0.14)
    drawOpticalText(sub, "Aspect Ratio", x: r.minX + 20, cy: r.minY + 28, font: makeFont(15, .semibold), color: rgba(15, 23, 42, 1))
}
```

`pad: 44` reserves margin around `rect` in the temporary bitmap so `blur: 28, sy: 12` shadows never clip at the offscreen buffer boundary.

---

## 4. CameraRig (Screen-Studio-Style Zoom & Focus Tracking)

`CameraRig` interpolates `(cx, cy, zoom)` across sorted keyframes using `easeInOutCubic`:

```swift
let camera = CameraRig([
    CameraKeyframe(t: 0.00, cx: 960,  cy: 540, zoom: 1.00), // Wide establishing frame
    CameraKeyframe(t: 0.55, cx: 640,  cy: 335, zoom: 1.44), // Track tab switch
    CameraKeyframe(t: 2.15, cx: 1345, cy: 648, zoom: 1.55), // Macro focus on popover slider
    CameraKeyframe(t: 5.40, cx: 960,  cy: 540, zoom: 1.00), // Return wide for seamless loop
])
```

**Framing formula**: At zoom `Z` centered on `(cx, cy)`, the visible logical viewport spans:
- `X ∈ [cx - 960 / Z, cx + 960 / Z]`
- `Y ∈ [cy - 540 / Z, cy + 540 / Z]`

Always verify your active card + shadow (`rect.maxY + 28`) fits inside `cy + 540 / Z`.

---

## 5. Complete Template Catalog (`examples/` 1:1 Reference)

Build one example at a time with the shared engine. The table below lists the starter and eight motion studies. For an existing screenshot use [09 · Screenshot overlay](examples/09_screenshot_overlay.swift).

## 6. Monotonic Video Decoding & Sandbox Recovery

- **`SequentialVideoReader`**: Hardware `AVAssetReader` pipelines decode sequentially. Never pass decreasing `targetSeconds`. If a video loops or splits across two beats, instantiate two `SequentialVideoReader` instances.
- **Sandbox `-11834` / `-11821` Handling**: When running inside restricted agent sandboxes that block `VideoToolbox`, either execute the compiled binary outside the sandbox or pass `--png-seq` and encode the resulting PNG frames via software `libx264`.


## Swift workflow

### 0. Pre-Flight Environment Check
Before compiling, verify macOS Command Line Tools once:
```bash
xcode-select -p && swiftc --version && which avconvert
```

### 1. Input Contract & Visual Token Extraction (Zero Hardcoded Product Assumptions)
- **Never assume or leak another product's UI**: Do **not** hardcode arbitrary tab names, credit counters, model names, or domain colors unless specified by the user or an explicitly chosen preset in [presets/](presets/).
- **Extract tokens from the user's real UI screenshots first**:
  - `<CanvasBg>` / `<SurfaceFill>` / `<BorderHex>` / `<AccentHex>`
  - `<NavigationTabs>` (exact tab order, icons, and active pill geometry)
  - `<ActionToolbar>` (exact labels, chevron indicators `⌄`, and primary CTA shape)
  - `<ContentAssets>` (brand SVG/PNG wordmark, input media, before/after results, or embedded `.mp4` clips)
- **Clean, distraction-free UI reconstruction**: Reconstruct only the UI regions needed to prove the user's described operation (core navigation, active list/workspace, target controls, and feedback state). Omit login walls, promotional badges, noisy sidebars, and unrelated widgets so the viewer's eye stays locked on the feature delta.
- **Optional `ui.json` component rendering**: When the user explicitly supplies a local `ui.json` scene from [WEB-UI.md](WEB-UI.md), compile with [core/WebUIScene.swift](core/WebUIScene.swift) to decode and render components/layers natively on the same 1920×1080 coordinate transform, reporting unsupported `asset` layers explicitly.
- **Existing screenshot overlay**: When the user supplies a finished screenshot for a quick pointer/camera highlight, start with [the overlay](examples/09_screenshot_overlay.swift) and move only the cursor, camera, or explicitly requested layers.
- **Aspect-preserving SVG rasterization**: Never use `qlmanage -t` (it crops wide SVGs into `1:1` squares). Rasterize SVGs at 4× Retina resolution while preserving exact `viewBox` proportions via the bundled native script:
  ```bash
  swift scripts/svg2png.swift path/to/logo.svg output/logo_4x.png --scale 4.0
  # Alternative if librsvg is installed: rsvg-convert -z 4 path/to/logo.svg -o output/logo_4x.png
  ```

### 2. Select Archetype & Compile Against `core/DemoEngine.swift`
Do not rewrite `CVPixelBuffer`, `AVAssetWriter`, `CTFontGetCapHeight`, offscreen shadow compositing, or audio muxing boilerplate from scratch. Import [core/DemoEngine.swift](core/DemoEngine.swift) (see `< 80`-line [examples/00_minimal_starter.swift](examples/00_minimal_starter.swift) and the rendering notes above) and adapt the closest blueprint from `examples/`:

| # | Universal Archetype | Duration | Reference Template |
| :--- | :--- | :--- | :--- |
| **00** | Minimal compile & Gate-2 verify starter (`< 80` lines) | `3.2s` | [examples/00_minimal_starter.swift](examples/00_minimal_starter.swift) |
| **01** | **Kinetic Brand Launch** — Spring typography, dark studio card, foley accents | `4.8–6.5s` | [examples/01_kinetic_brand_launch.swift](examples/01_kinetic_brand_launch.swift) |
| **02** | **Pseudo-3D Layer Lift** — Isometric tilt, Z-depth separation, callout tags | `4.8–6.0s` | [examples/02_layered_3d_lift.swift](examples/02_layered_3d_lift.swift) |
| **03** | **Workbench & Parameter Flow** — Gliding tab pill, fast typing, popover slider, camera follow | `5.5–8.5s` | [examples/03_workbench_param_flow.swift](examples/03_workbench_param_flow.swift) |
| **04** | **Live Sampling & Inspector Tune** — Precision glass loupe drag + synced swatch/property cards | `5.0–7.0s` | [examples/04_smart_inspector_tune.swift](examples/04_smart_inspector_tune.swift) |
| **05** | **Parametric Node Graph** — 60fps node drag, auto-routed Bezier connectors, theme toggle | `4.8–7.0s` | [examples/05_parametric_node_graph.swift](examples/05_parametric_node_graph.swift) |
| **06** | **Shared-Element Gallery Lightbox** — Multi-card grid with eased zoom-to-center modal loop | `5.0–7.5s` | [examples/06_shared_element_gallery.swift](examples/06_shared_element_gallery.swift) |
| **07** | **Canvas Region Edit** — Brush mask stroke, offscreen in-place prompt, shimmer wipe reveal | `5.4–8.0s` | [examples/07_canvas_brush_edit.swift](examples/07_canvas_brush_edit.swift) |
| **08** | **Cross-App Layered Smart Align** — Export menu -> Slide/Canvas editor, smart guides & X/Y HUD | `5.6–8.5s` | [examples/08_cross_app_smart_align.swift](examples/08_cross_app_smart_align.swift) |

Optional domain token starters live in [presets/ai-copilot-saas.md](presets/ai-copilot-saas.md), [presets/creative-canvas-editor.md](presets/creative-canvas-editor.md), and [presets/node-workflow-builder.md](presets/node-workflow-builder.md).

### 3. Non-Negotiable Motion, Camera & Pacing Rules
1. **Optical Text Centering**: Always render single-line UI labels via `drawOpticalText(...)` (`cy + CTFontGetCapHeight(font) / 2.0`). Never center buttons or badges with raw `fontSize / 2` or `descender`.
2. **Unified Offscreen Popovers**: Render transient menus, dropdowns, and floating modals inside `renderOffscreenSheet(ctx, rect: ..., alpha: ...)` so shadows and inner dividers fade as a single pre-composited layer without alpha bleed.
3. **Camera Follow Framing (`CameraRig`)**: Start wide (`zoom = 1.0`) to orient the viewer, zoom smoothly (`1.35×–1.60×` via `easeInOutCubic`) onto active micro-controls (tabs, sliders, brush masks, coordinate HUDs), verify active cards + drop shadows keep `>= 24pt` margin from viewport edges, and pull back to `1.0×` before loop end.
4. **Snappy Pacing & Explicit `BeatTimeline` Assertions**:
   - Prompt typing `<= 0.90s`; cursor travel `0.26–0.42s`; popover entrance `0.18–0.24s`; hold `>= 0.70s` on final outcome.
   - Declare all beats in `BeatTimeline(duration:fps:beats:)` so `validateAndPrint` asserts `0 <= start <= end <= duration` at startup.
5. **Embedded Video Playback**: When compositing real `.mp4` clips inside a UI canvas, use `SequentialVideoReader` (strictly monotonic forward PTS; instantiate a fresh reader per clip or timeline restart — never seek backward).


### Verify a Swift scene

Compile from the repository root with a macOS 13 deployment target. The original examples use the synchronous writer API for compatibility. Building with a macOS 27 deployment target may show newer deprecations.

```sh
mkdir -p output
swiftc -target "$(uname -m)-apple-macos13.0" -O core/DemoEngine.swift examples/09_screenshot_overlay.swift -o output/overlay
./output/overlay --preview
./output/overlay
./output/overlay --verify output/overlay.mp4
```

For your own image, add `--image path/to/app.png --point 0.75 0.42` to the preview and render commands. Coordinates are fractions of the source image from the upper left. This template illustrates one click without claiming an unseen state change.

Review the preview sheet for the click landing, readable labels, camera margins and clipping. The verifier samples eight decoded frames for black output and checks video geometry, duration and nominal fps. For scenes requesting Foley it also checks that an audio track exists and that start, duration and end each match within 150 ms. Listen to the result to judge level and timing.

When hardware encoding fails, use `--png-seq` with the same inputs. The engine prints the FFmpeg command and exports a stereo WAV when the scene requests Foley, plus a GIF when the scene requests one. Inspect the output paths before running the printed command. A sandbox may also prevent native decoding. Report any skipped verification.

## Screenshot workflow

See [Editable timelines](TIMELINE.md) for capture, recovery and the shot schema.
