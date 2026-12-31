# Swift Code-Reconstructed Demo Workflow

Use this route on **macOS 13+** with Xcode Command Line Tools for crisp, zero-blur `1920×1080 60fps` UI interactions, camera tracking, offscreen popovers, and procedural `44.1 kHz` stereo Foley built on [core/DemoEngine.swift](../core/DemoEngine.swift).

---

## 0. Pre-Flight Check

```bash
xcode-select -p && swiftc --version && which avconvert
```

If `swiftc` is unavailable (Linux/Windows), switch to [screenshot-workflow.md](screenshot-workflow.md).

---

## 1. Choose the Right Swift Fidelity (Avoid Distorted Fake UI)

- **Clean UI Code Reconstruction (`examples/01..08`)**: Best when the demo focuses on **2–4 sequential operations** across a clean, simplified interface (3–5 core controls, tabs, popovers, sliders, node graphs, canvas masks). Ask the user for **1–3 reference screenshots** first, then strip clutter and rebuild only the essential chrome cleanly in Swift.
- **Real Screenshot Overlay (`examples/09_screenshot_overlay.swift`)**: Use when the real interface contains **dense data tables, complex enterprise forms, or multi-panel dashboards**. Composite the user's real screenshot via `drawAspectFillImage` and animate only the camera, vector cursor, localized highlight/popover, and click Foley — never hand-code a distorted fake table from scratch.
- **Optional Local `ui.json` Rendering ([core/WebUIScene.swift](../core/WebUIScene.swift))**: Use only when the user hands over a local `ui.json` exported from [WEB-UI.md](../WEB-UI.md). Decodes `box`, `text`, and `svg` layers natively on the 1920×1080 coordinate transform and explicitly reports unsupported `asset` layers without masking them behind a full-page screenshot.

---

## 2. 5-Item Simplification Brief (Lock Before Coding)

Extract from the user's screenshots (never leak hardcoded product names, credits, or colors from unrelated products):

1. **`<Palette>`**: `<CanvasBg>`, `<SurfaceFill>`, `<BorderHex>`, `<AccentHex>`
2. **`<KeepRegions>`**: Only the 2–4 UI blocks required by the flow (`<NavigationTabs>`, active list/canvas, `<ActionToolbar>`, feedback bar)
3. **`<DropClutter>`**: Explicitly omit login modals, promotional badges, unrequested avatars, noisy status bars, ads, and private data
4. **`<ActionBeats>`**: 2–4 sequential actions driven by single-source-of-truth timing constants (`tAction1`, `tAction2`, ...) so editing one timestamp shifts cursor, click dip, state transition, camera, and Foley together
5. **`<ContentAssets>`**: Optional user-supplied SVG/PNG wordmark, artwork, cutouts, or embedded `.mp4` clips

Rasterize SVGs at 4× Retina without square cropping (`qlmanage -t` crops wide SVGs):
```bash
swift scripts/svg2png.swift path/to/logo.svg output/logo_4x.png --scale 4.0
```

---

## 3. Select Archetype & Reuse `core/DemoEngine.swift`

Never rewrite `CVPixelBuffer`, `AVAssetWriter`, `CTFontGetCapHeight`, offscreen shadow compositing, or Foley audio muxing. Compile directly with [core/DemoEngine.swift](../core/DemoEngine.swift) (full API reference in [GUIDE.md](../GUIDE.md)):

| # | Universal Archetype | Duration | Template |
| :--- | :--- | :--- | :--- |
| **00** | Minimal compile & Gate-2 verify starter (`< 80` lines) | `3.2s` | [examples/00_minimal_starter.swift](../examples/00_minimal_starter.swift) |
| **01** | **Kinetic Brand Launch** — Spring typography, dark studio card, foley accents | `4.8–6.5s` | [examples/01_kinetic_brand_launch.swift](../examples/01_kinetic_brand_launch.swift) |
| **02** | **34° Pseudo-3D Layer Lift** — Isometric tilt, Z-depth separation, callout tags | `4.8–6.0s` | [examples/02_layered_3d_lift.swift](../examples/02_layered_3d_lift.swift) |
| **03** | **Workbench & Parameter Flow** — Gliding tab pill, fast typing, popover slider, camera follow | `5.5–8.5s` | [examples/03_workbench_param_flow.swift](../examples/03_workbench_param_flow.swift) |
| **04** | **Live Sampling & Inspector Tune** — Precision glass loupe drag + synced swatch/property cards | `5.0–7.0s` | [examples/04_smart_inspector_tune.swift](../examples/04_smart_inspector_tune.swift) |
| **05** | **Parametric Node Graph** — 60fps node drag, auto-routed Bezier connectors, theme toggle | `4.8–7.0s` | [examples/05_parametric_node_graph.swift](../examples/05_parametric_node_graph.swift) |
| **06** | **Shared-Element Gallery Lightbox** — Multi-card grid with spring zoom-to-center modal loop | `5.0–7.5s` | [examples/06_shared_element_gallery.swift](../examples/06_shared_element_gallery.swift) |
| **07** | **Canvas Region Edit** — Brush mask stroke, offscreen in-place prompt, shimmer wipe reveal | `5.4–8.0s` | [examples/07_canvas_brush_edit.swift](../examples/07_canvas_brush_edit.swift) |
| **08** | **Cross-App Layered Smart Align** — Export menu -> Slide/Canvas editor, smart guides & X/Y HUD | `5.6–8.5s` | [examples/08_cross_app_smart_align.swift](../examples/08_cross_app_smart_align.swift) |
| **09** | **Real Screenshot Overlay** — High-fidelity screenshot base + camera follow + vector cursor & click | `3.2s` | [examples/09_screenshot_overlay.swift](../examples/09_screenshot_overlay.swift) |

Optional token presets: [ai-copilot-saas.md](../presets/ai-copilot-saas.md), [creative-canvas-editor.md](../presets/creative-canvas-editor.md), [node-workflow-builder.md](../presets/node-workflow-builder.md).

---

## 4. Non-Negotiable Motion, Camera & Pacing Rules

1. **Optical Text Centering**: Use `drawOpticalText(...)` (`CTFontGetCapHeight`) for all single-line labels.
2. **Unified Offscreen Popovers**: Wrap menus, dropdowns, and modals in `renderOffscreenSheet(ctx, rect: ..., alpha: ...)` to prevent shadow/border alpha bleed.
3. **Continuous Camera Follow (`CameraRig`)**: Start wide (`1.0×`), zoom smoothly (`1.35×–1.65×`), keep zoom across same-region actions and pan smoothly to the next region **without resetting camera or cursor between clicks**, keep `>= 24pt` margin around active cards + shadows, and pull back to `1.0×` at the end.
4. **No Default Chrome**: Do not add giant titles, step numbers, progress bars, or editor panels unless explicitly requested.
5. **Snappy Pacing & `BeatTimeline`**: Typing `<= 0.90s`, cursor travel `0.26–0.42s`, popover entrance `0.18–0.24s`, final outcome hold `>= 0.70s`; assert all beats in `BeatTimeline`.
6. **Embedded Video**: Use `SequentialVideoReader` strictly monotonically (instantiate a fresh reader per segment/loop).

---

## 5. Dual-Gate Verification & Sandbox Recovery

Compile from the repository root with a macOS 13 deployment target (0 warnings):

```bash
mkdir -p output
swiftc -target "$(uname -m)-apple-macos13.0" -O core/DemoEngine.swift examples/<scene>.swift -o output/demo
./output/demo --preview
./output/demo
./output/demo --verify output/<name>.mp4
```

- **Gate 1 (`--preview`)**: Inspect `output/<name>_contact_sheet.png` for clean layout, CJK/Latin legibility, optical centering, cursor landing, and camera margins before full render.
- **Gate 2 (`--verify`)**: Decodes 8 frames from the actual `.mp4`, checks geometry, fps, duration, non-black luminance, and A/V sync (`<= 150ms` when Foley is present), and writes `output/<name>_verify_grid.png`.
- **Sandbox Recovery (`-11834` / `-11821` / `pixelBufferPool == nil`)**:
  - **Preferred**: Run only the compiled `./output/demo` binary outside the sandbox.
  - **Locked Sandbox Fallback**: Run `./output/demo --png-seq` to emit deterministic PNG frames + 44.1kHz stereo `_foley.wav` + GIF, then encode with the exact `ffmpeg` command printed by the binary.
