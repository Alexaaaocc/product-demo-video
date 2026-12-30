---
name: product-demo-video
description: >-
  Deterministic 1080p 60fps (plus 720p and looping GIF) product UI, brand launch,
  and documentation video skill in native macOS Swift (CoreGraphics, CoreText,
  ImageIO, AVFoundation). Use whenever building crisp, zero-blur product walkthroughs,
  feature launch promos, camera-tracked UI interactions, canvas editing demos,
  node/diagram editors, 3D layered breakdowns, or multi-style showcases from
  UI screenshots and vector/media assets.
---

# Product Demo Video（通用产品演示视频引擎）

> **干什么的**：一套**完全产品无关（Product-Agnostic）**的代码驱动产品演示与品牌动效视频制作 Skill。通过共享原生 macOS Swift 内核 [core/DemoEngine.swift](core/DemoEngine.swift) 按帧确定性渲染 `1920×1080 60fps` 视频（含 `44.1kHz` 程序化立体声音效）与高帧率循环 GIF，彻底替代模糊掉帧的屏幕录制。
>
> **核心工程能力**：
> - **8 大跨行业通用交互原型**：品牌弹性字体开场、34° 伪 3D 图层拆解、多模式工作台与参数滑块、放大镜取样与属性实时联动、节点图拖拽与贝塞尔连线、共享元素放大灯箱、画布涂抹局部重绘、跨应用分层导出与智能对齐 HUD。
> - **Screen Studio 级微距镜头跟随（`CameraRig`）**：支持关键帧缩放与焦点平滑追踪，自动兼顾全景交代与微距特写。
> - **零外部依赖跨宿主双门禁质检**：内置 `--preview`（1 秒生成 8 帧静态拼图）与 `--verify`（原生 `AVFoundation` 回读解码编码后的 `.mp4` 成片并导出验证网格，无需安装 `ffmpeg`），在 Claude Code、Codex、Antigravity 等任意终端或 GUI Agent 中均可 100% 闭环执行。

### 视觉原型速览（与 `examples/01..08` 严格一一对应）
- **01 · 品牌弹性开场**（[01_kinetic_brand_launch.gif](demos/01_kinetic_brand_launch.gif)） | **02 · 34° 伪 3D 图层拆解**（[02_layered_3d_lift.gif](demos/02_layered_3d_lift.gif)）
- **03 · 工作台参数流 + 镜头跟随**（[03_workbench_param_flow.gif](demos/03_workbench_param_flow.gif)） | **04 · 画布放大镜采样 + 实时属性**（[04_smart_inspector_tune.gif](demos/04_smart_inspector_tune.gif)）
- **05 · 节点图实时连线 + 主题切换**（[05_parametric_node_graph.gif](demos/05_parametric_node_graph.gif)） | **06 · 多卡片画廊 + 共享元素灯箱**（[06_shared_element_gallery.gif](demos/06_shared_element_gallery.gif)）
- **07 · 画布涂抹遮罩 + 原位编辑揭示**（[07_canvas_brush_edit.gif](demos/07_canvas_brush_edit.gif)） | **08 · 跨应用分层导出 + 智能对齐 HUD**（[08_cross_app_smart_align.gif](demos/08_cross_app_smart_align.gif)）

---

## Agent Execution Spec (Product-Agnostic Contract)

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
- **Code-built chrome, external files only for content**: Draw all app windows, tabs, cards, dropdowns, popovers, brush masks, selection handles, smart guides, coordinate HUDs, and cursors procedurally in Swift. Load external raster/video files only for logos, user artwork, cutouts, and generated video clips.
- **Minimize peripheral clutter**: Omit unrequested account avatars, noisy status bars, or distracting background widgets so the viewer's eye stays locked on the feature delta.
- **Aspect-preserving SVG rasterization**: Never use `qlmanage -t` (it crops wide SVGs into `1:1` squares). Rasterize SVGs at 4× Retina resolution while preserving exact `viewBox` proportions via the bundled native script:
  ```bash
  swift scripts/svg2png.swift path/to/logo.svg output/logo_4x.png --scale 4.0
  # Alternative if librsvg is installed: rsvg-convert -z 4 path/to/logo.svg -o output/logo_4x.png
  ```

### 2. Select Archetype & Compile Against `core/DemoEngine.swift`
Do not rewrite `CVPixelBuffer`, `AVAssetWriter`, `CTFontGetCapHeight`, offscreen shadow compositing, or audio muxing boilerplate from scratch. Import [core/DemoEngine.swift](core/DemoEngine.swift) (see `< 80`-line [examples/00_minimal_starter.swift](examples/00_minimal_starter.swift) and full API details in [GUIDE.md](GUIDE.md)) and adapt the closest blueprint from `examples/`:

| # | Universal Archetype | Duration | Reference Template |
| :--- | :--- | :--- | :--- |
| **00** | Minimal compile & Gate-2 verify starter (`< 80` lines) | `3.2s` | [examples/00_minimal_starter.swift](examples/00_minimal_starter.swift) |
| **01** | **Kinetic Brand Launch** — Spring typography, dark studio card, foley accents | `4.8–6.5s` | [examples/01_kinetic_brand_launch.swift](examples/01_kinetic_brand_launch.swift) |
| **02** | **34° Pseudo-3D Layer Lift** — Isometric tilt, Z-depth separation, callout tags | `4.8–6.0s` | [examples/02_layered_3d_lift.swift](examples/02_layered_3d_lift.swift) |
| **03** | **Workbench & Parameter Flow** — Gliding tab pill, fast typing, popover slider, camera follow | `5.5–8.5s` | [examples/03_workbench_param_flow.swift](examples/03_workbench_param_flow.swift) |
| **04** | **Live Sampling & Inspector Tune** — Precision glass loupe drag + synced swatch/property cards | `5.0–7.0s` | [examples/04_smart_inspector_tune.swift](examples/04_smart_inspector_tune.swift) |
| **05** | **Parametric Node Graph** — 60fps node drag, auto-routed Bezier connectors, theme toggle | `4.8–7.0s` | [examples/05_parametric_node_graph.swift](examples/05_parametric_node_graph.swift) |
| **06** | **Shared-Element Gallery Lightbox** — Multi-card grid with spring zoom-to-center modal loop | `5.0–7.5s` | [examples/06_shared_element_gallery.swift](examples/06_shared_element_gallery.swift) |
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

### 4. Cross-Host Dual-Gate Quality Verification & Sandbox Recovery

#### Gate 1 — Fast Contact-Sheet Layout Check (`< 1s`)
Before full encoding, run with `--preview` and inspect the generated `output/<name>_contact_sheet.png` using your host's standard image viewer/reader:
```bash
swiftc -O core/DemoEngine.swift examples/<scene>.swift -o output/demo
./output/demo --preview
```
Check: optical text centering in pills, zero text truncation, clean popover shadow clearance, cursor landing inside target bounds, and camera zoom margins.

#### Gate 2 — Post-Encode MP4 Verification (Works in ALL Terminal & GUI Agents)
1. **Universal Native Verification (Zero `ffmpeg` required)**:
   ```bash
   ./output/demo
   ./output/demo --verify output/<name>.mp4
   ```
   `--verify` opens the actual encoded `.mp4` via `AVURLAsset` + `AVAssetImageGenerator`, asserts resolution, nominal frame rate, duration, and non-black pixel luminance across 8 decoded timestamps, and writes `output/<name>_verify_grid.png`. Inspect `output/<name>_verify_grid.png` (and directly view `output/<name>.mp4` if your host supports native video inspection).
2. **Optional `ffprobe` / `ffmpeg` Check (if installed)**:
   ```bash
   ffprobe -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate,bit_rate,duration -of default=noprint_wrappers=1 output/<name>.mp4
   ```

#### macOS Sandbox `VideoToolbox` Error Recovery (`-11834` / `-11821`)
If `AVAssetWriter` or `AVAssetReader` fails with `AVFoundationErrorDomain -11834`, `-11821`, or `pixelBufferPool == nil`:
1. **Explain clearly**: macOS command sandboxing blocked hardware `VideoToolbox` encoder/decoder access.
2. **Recovery Path A (Preferred)**: Compile inside the workspace, then run **only** the compiled `./output/demo` binary outside the sandbox.
3. **Recovery Path B (Locked Sandbox Fallback)**: Run `./output/demo --png-seq` to render deterministic PNG frames via pure CPU `CoreGraphics`, then encode with software `ffmpeg -framerate 60 -i output/<name>_frames/frame_%04d.png -c:v libx264 -pix_fmt yuv420p output/<name>.mp4`.
