# Product Demo Video (`product-demo-video`)

Deterministic **1080p 60fps** (plus `--720p` web-light and looping GIF) product UI, brand launch, and documentation video engine + AI Agent Skill built in **100% native macOS Swift** (`CoreGraphics` · `CoreText` · `ImageIO` · `AVFoundation`) — zero screen-recording blur, zero Electron/browser jitter, zero third-party Swift packages.

> **中文速览**：一套跨行业通用的产品功能演示与品牌动效视频生成引擎 + AI Agent Skill。用原生 macOS Swift 代码按帧确定性渲染 `1920×1080 60fps` MP4（含 `44.1kHz` 程序化立体声交互音效）与轻量循环 GIF，内置光学字高居中（`CTFontGetCapHeight`）、离屏阴影统一合成（`renderOffscreenSheet`）、丝滑镜头推拉跟随（`CameraRig`）与零 `ffmpeg` 依赖的成片回读自检器（`--verify`）。

---

## 8 Universal Motion Archetypes (1:1 Template & Source Mapping)

<table>
  <tr>
    <td width="50%" align="center">
      <img src="demos/01_kinetic_brand_launch.gif" width="100%" alt="01 Kinetic Brand Launch" /><br/>
      <sub><b>01 · Kinetic Brand Launch</b> · <a href="examples/01_kinetic_brand_launch.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="demos/02_layered_3d_lift.gif" width="100%" alt="02 Layered 3D Lift" /><br/>
      <sub><b>02 · 34° Pseudo-3D Layer Lift</b> · <a href="examples/02_layered_3d_lift.swift">Source</a></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="demos/03_workbench_param_flow.gif" width="100%" alt="03 Workbench Param Flow" /><br/>
      <sub><b>03 · Workbench & Slider Flow (Camera Follow)</b> · <a href="examples/03_workbench_param_flow.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="demos/04_smart_inspector_tune.gif" width="100%" alt="04 Smart Inspector Tune" /><br/>
      <sub><b>04 · Live Sampling Loupe & Inspector</b> · <a href="examples/04_smart_inspector_tune.swift">Source</a></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="demos/05_parametric_node_graph.gif" width="100%" alt="05 Parametric Node Graph" /><br/>
      <sub><b>05 · Parametric Node Graph & Bezier Routing</b> · <a href="examples/05_parametric_node_graph.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="demos/06_shared_element_gallery.gif" width="100%" alt="06 Shared Element Gallery" /><br/>
      <sub><b>06 · Multi-Style Grid & Shared-Element Lightbox</b> · <a href="examples/06_shared_element_gallery.swift">Source</a></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="demos/07_canvas_brush_edit.gif" width="100%" alt="07 Canvas Brush Edit" /><br/>
      <sub><b>07 · Canvas Brush Mask & In-Place Prompt</b> · <a href="examples/07_canvas_brush_edit.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="demos/08_cross_app_smart_align.gif" width="100%" alt="08 Cross-App Smart Align" /><br/>
      <sub><b>08 · Layered Export & Smart Alignment HUD</b> · <a href="examples/08_cross_app_smart_align.swift">Source</a></sub>
    </td>
  </tr>
</table>

---

## Prerequisites & Pre-Flight Check

- **OS**: macOS 13.0+ (Apple Silicon or Intel)
- **Toolchain**: Xcode Command Line Tools (`swiftc` + Apple system frameworks only; `ffmpeg` is optional and **not** required)

Run the pre-flight check before building:

```bash
xcode-select -p && swiftc --version && which avconvert
```

---

## 60-Second Quick Start (Minimal `< 80`-Line Starter)

Compile and verify [examples/00_minimal_starter.swift](examples/00_minimal_starter.swift) against the shared kernel [core/DemoEngine.swift](core/DemoEngine.swift):

```bash
# 1. Compile shared kernel + minimal 3.2s starter
swiftc -O core/DemoEngine.swift examples/00_minimal_starter.swift -o output/starter

# 2. Gate 1 (< 1s): Export 8-frame contact sheet PNG without encoding video
./output/starter --preview

# 3. Render 1080p60 H.264 MP4 with procedural 44.1kHz stereo foley clicks
./output/starter

# 4. Gate 2 (Zero-ffmpeg native post-encode verifier): Decode the real .mp4 & assert stream health
./output/starter --verify output/00_minimal_starter.mp4
```

### Supported CLI Flags on Every `DemoEngine` Binary
| Flag | Behavior |
| :--- | :--- |
| *(default)* | Encodes `1920×1080 @ 60fps` H.264 High Profile `.mp4` (+ stereo AAC foley & optional looping `.gif`) |
| `--720p` | Scales logical `1920×1080` canvas cleanly to `1280×720 @ 60fps` (`12 Mbps`) |
| `--preview` | **Gate 1**: Skips video encoding and outputs `output/<name>_contact_sheet.png` (`4×2` grid) in `< 1s` |
| `--verify <mp4>` | **Gate 2**: Re-opens the encoded `.mp4` via `AVURLAsset` + `AVAssetImageGenerator`, asserts geometry/FPS/duration/non-black frames, and writes `<name>_verify_grid.png` |
| `--png-seq` | **Sandbox Fallback**: Writes numbered PNG frames via CPU `CoreGraphics` when macOS sandbox blocks hardware `VideoToolbox` (`-11834` / `-11821`) |

---

## Installing as an AI Agent Skill

Clone into your agent's skill discovery directory (`Claude Code`, `Codex`, `Antigravity`, or `Cursor`):

```bash
# Claude Code
git clone https://github.com/Alexaaaocc/product-demo-video.git ~/.claude/skills/product-demo-video

# Codex / Universal .agents root
git clone https://github.com/Alexaaaocc/product-demo-video.git ~/.agents/skills/product-demo-video
```

## Repository Structure

```text
product-demo-video/
├── README.md                              # Setup, pre-flight checks & 60-second quick start
├── SKILL.md                               # Product-agnostic AI Agent execution contract & QA gates
├── GUIDE.md                               # CoreGraphics / CoreText / AVFoundation engineering manual
├── core/
│   └── DemoEngine.swift                   # Shared 60fps kernel (CameraRig, OpticalText, OffscreenSheet, FoleySynth, --verify)
├── scripts/
│   └── svg2png.swift                      # Aspect-preserving native Retina SVG -> PNG rasterizer
├── examples/
│   ├── 00_minimal_starter.swift           # < 80-line standalone starter
│   ├── 01_kinetic_brand_launch.swift      # Archetype 01: Kinetic typography & dark studio launch
│   ├── 02_layered_3d_lift.swift           # Archetype 02: 34° isometric multi-layer depth separation
│   ├── 03_workbench_param_flow.swift      # Archetype 03: Multi-tab workbench, popover slider & camera follow
│   ├── 04_smart_inspector_tune.swift      # Archetype 04: Precision glass sampling loupes & live HEX cards
│   ├── 05_parametric_node_graph.swift     # Archetype 05: Live 60fps node dragging, Bezier routing & theme toggle
│   ├── 06_shared_element_gallery.swift    # Archetype 06: Multi-style card wall & shared-element zoom lightbox
│   ├── 07_canvas_brush_edit.swift         # Archetype 07: Region brush mask, in-place prompt & wipe reveal
│   └── 08_cross_app_smart_align.swift     # Archetype 08: Layered export, smart alignment guides & X/Y HUD
├── presets/
│   ├── ai-copilot-saas.md                 # Domain preset A: AI SaaS & Copilot workbench tokens
│   ├── creative-canvas-editor.md          # Domain preset B: Design / image / video canvas editor tokens
│   └── node-workflow-builder.md           # Domain preset C: DevTools & node-graph builder tokens
└── demos/
    └── 01..08_*.gif                       # Rendered preview loops matching examples/ 1:1
```
