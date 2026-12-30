# Swift CoreGraphics & AVFoundation Engineering Manual (`GUIDE.md`)

Complete engineering reference for [core/DemoEngine.swift](core/DemoEngine.swift) and the 8 universal scene templates in [examples/](examples/).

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

All 9 Swift files in `examples/` (`00` starter + `01..08` archetypes) compile individually with `core/DemoEngine.swift` and use the bundled artwork in `assets/`:

1. **`examples/00_minimal_starter.swift`** (`< 80` lines): Minimal card + button click + offscreen popover + `CameraRig` + `FoleySynth` (`mkdir -p output
swiftc -O core/DemoEngine.swift examples/00_minimal_starter.swift -o output/starter`).
2. **`examples/01_kinetic_brand_launch.swift`**: Dark studio background, spring-eased kinetic wordmark assembly, co-brand pill track, and macro prompt bar zoom.
3. **`examples/02_layered_3d_lift.swift`**: Isometric card tilt (`CGAffineTransform` shear/scale projection) separating background, enlarged details, and floating callout badges across 4 Z-planes.
4. **`examples/03_workbench_param_flow.swift`**: macOS desktop window, 4-mode gliding tab pill, fast 2-line prompt typing, offscreen aspect-ratio & live duration slider popover synced to CTA counter, full `CameraRig` tracking.
5. **`examples/04_smart_inspector_tune.swift`**: Coastal sunset image, 5 spring-popped glass sampling loupes, live cursor drag across sky updating swatch color & HEX code in real time with camera follow.
6. **`examples/05_parametric_node_graph.swift`**: Blue-to-green theme switch, live 60fps node card dragging, cubic Bezier connectors re-routing per frame, and dashed snap guides.
7. **`examples/06_shared_element_gallery.swift`**: `3×2` artwork cards with 2-beat shared-element eased zoom into a centered dim-backdrop lightbox modal.
8. **`examples/07_canvas_brush_edit.swift`**: Creative studio canvas, `Region Edit` tool activation, translucent violet brush stroke mask, offscreen in-place prompt popover, and golden shimmer wipe reveal.
9. **`examples/08_cross_app_smart_align.swift`**: `Export ⌄` dropdown selecting `Editable Slides (.pptx)`, cross-app chrome morph into Slide Deck Editor, decoupled layer drag, magenta Smart Alignment Guides, and live `X/Y ✓ Snap` HUD.

---

## 6. Monotonic Video Decoding & Sandbox Recovery

- **`SequentialVideoReader`**: Hardware `AVAssetReader` pipelines decode sequentially. Never pass decreasing `targetSeconds`. If a video loops or splits across two beats, instantiate two `SequentialVideoReader` instances.
- **Sandbox `-11834` / `-11821` Handling**: When running inside restricted agent sandboxes that block `VideoToolbox`, either execute the compiled binary outside the sandbox or pass `--png-seq` and encode the resulting PNG frames via software `libx264`.

## Screenshot workflow

Use this route for real screen states, tutorials or localized walkthroughs. The Python path exports silent H.264 MP4s. For drags, typing, live sampling, layered objects or sound effects, use the Swift scenes.

1. Collect screenshots at consistent resolution. Remove private details before using the captures. Use [the local editor](scripts/editor.html) to select files from **one folder**, place focus points by clicking or using arrow keys, and download `shots.json` to that folder. The editor saves filenames and settings only. A font path may disclose a local user name, so review the JSON before sharing.
2. Alternatively, initialize a new file from the command line. The command prints each image’s dimensions, estimated dominant surface and accent. It leaves existing configs untouched.
3. Edit the generated shot list. Preview each target, then render.

```sh
python scripts/screens.py output/walk.json --init captures/start.png captures/result.png
python scripts/screens.py output/walk.json --preview -o output/check.png
python scripts/screens.py output/walk.json -o output/review.mp4
python -m unittest discover -s tests
```

### Shot list

[Working example](examples/desk.json) · [Renderer](scripts/screens.py)

| Key | Meaning |
| --- | --- |
| `width` / `fps` | 1280 or 1920, with 16:9 output. Choose 24, 30 or 60 fps. |
| `font` | Optional local TTF, OTF or TTC file. Required for non-ASCII titles. Check glyphs in the preview. |
| `accent` | Optional `#RRGGBB` theme color. Otherwise the renderer estimates a color per screenshot, falling back to blue for neutral content. |
| `scenes` | 1–60 entries. Image and font paths resolve from the JSON folder. Output paths resolve from the current directory. |
| `image` / `frame` | Local PNG, JPEG, WebP or GIF. The optional zero-based frame selects a still, default 0. |
| `title` | One line. Shorten long headings until they fit. |
| `focus` | Normalized [x, y] measured from the top left. [0.5, 0.5] is the center. |
| `zoom` / `seconds` | 1–3×, default 1.35. Duration 1.5–30 seconds, default 2.5. Each scene rounds to the nearest frame. |

The initial view preserves the screenshot’s aspect ratio. The camera stays inside the image and returns to the wide view before the next shot. Each transition occupies the opening 0.15 seconds of the incoming scene. The preview uses three samples per scene and omits transitions. Inspect the final clip for legibility, cropping and pacing.

The exporter checks every decoded frame for dimensions, timing and nearly uniform luminance, then checks the frame count. A failed check leaves the previous output in place. If FFmpeg reports an unknown encoder or filter, select a build with libx264 and showinfo via `IMAGEIO_FFMPEG_EXE`.
