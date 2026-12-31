# 再也不用录屏啦（no-more-screen-recording）

**Share 1–3 screenshots or a rough recording. Reconstruct a crisp 1080p60 demo in code.** Ask the user for reference screenshots and the desired operation flow, strip clutter, and render a deterministic native macOS Swift walkthrough with editable camera follow, Bezier pointer trajectories, and 44.1 kHz stereo Foley — or repair a user-supplied recording without re-recording.

告别模糊掉帧与点错重录：向用户要 1–3 张参考截图与操作步骤，去掉弹窗与杂讯后用 Swift 代码重构 1080p60 丝滑演示（内置 8 大通用交互原型、连续运镜与双门禁验收）；若用户已有录屏，也可直接切片修补。不假设 AI 拥有浏览器登录、自动截图或系统录屏权限。

[Agent guide](SKILL.md) · [Swift workflow](references/swift-workflow.md) · [Screenshot & recording workflow](references/screenshot-workflow.md) · [Optional local ui.json](WEB-UI.md)

## Primary workflow: Reference screenshots → clean code reconstruction

Ask the user for **1–3 reference screenshots** (or a rough recording) and the **2–4 operations** they want to demonstrate. Extract only the real visual tokens (colors, typography, layout skeleton, key copy), strip login modals, ads, and redundant chrome, and reconstruct the interactive flow in native macOS Swift on [core/DemoEngine.swift](core/DemoEngine.swift).

默认主线：向用户要 1–3 张参考截图与想演示的操作步骤，提取真实配色、字体层级与核心结构，去掉弹窗与杂讯，用 Swift 代码重构干净整洁的界面与连续运镜交互。如果用户已经提供了粗录屏或成品截图序列，再走下方的修补时间线。

## Optional: Local `ui.json` layer extraction

When you already run Node.js 20+ and Playwright locally (or receive a `ui.json` file), [WEB-UI.md](WEB-UI.md) extracts DOM boxes, CSS styles, text runs, and SVG geometry into an offline scene that [core/WebUIScene.swift](core/WebUIScene.swift) can decode and render natively. Images and canvases remain explicit placeholders rather than full-page screenshot backgrounds.

## Try a retake

From a local checkout with Python 3.10+ in a virtual environment, run

```sh
python -m pip install -r requirements.txt
python scripts/screens.py examples/retake.json --preview
python scripts/screens.py examples/retake.json
```

Open `output/retake.mp4`. Change `click` in [the example](examples/retake.json) from 0.48 to 0.72 and rerun. The same two images now switch later. Use `--scene 1` for a separate one-shot export. With uv, `uv run scripts/screens.py examples/retake.json` resolves dependencies inline.

## Eight Swift motion studies

These concept scenes demonstrate custom UI motion with simulated product states. Each GIF links to its source below.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/01_kinetic_brand_launch.gif" width="100%" alt="01 Kinetic Brand Launch" /><br/>
      <sub><b>01 · Kinetic Brand Launch</b> · <a href="examples/01_kinetic_brand_launch.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/02_layered_3d_lift.gif" width="100%" alt="02 Layered 3D Lift" /><br/>
      <sub><b>02 · Exploded layer view</b> · <a href="examples/02_layered_3d_lift.swift">Source</a></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/03_workbench_param_flow.gif" width="100%" alt="03 Workbench Param Flow" /><br/>
      <sub><b>03 · Workbench & Slider Flow (Camera Follow)</b> · <a href="examples/03_workbench_param_flow.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/04_smart_inspector_tune.gif" width="100%" alt="04 Smart Inspector Tune" /><br/>
      <sub><b>04 · Live Sampling Loupe & Inspector</b> · <a href="examples/04_smart_inspector_tune.swift">Source</a></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/05_parametric_node_graph.gif" width="100%" alt="05 Parametric Node Graph" /><br/>
      <sub><b>05 · Parametric Node Graph & Bezier Routing</b> · <a href="examples/05_parametric_node_graph.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/06_shared_element_gallery.gif" width="100%" alt="06 Shared Element Gallery" /><br/>
      <sub><b>06 · Multi-Style Grid & Shared-Element Lightbox</b> · <a href="examples/06_shared_element_gallery.swift">Source</a></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/07_canvas_brush_edit.gif" width="100%" alt="07 Canvas Brush Edit" /><br/>
      <sub><b>07 · Canvas Brush Mask & In-Place Prompt</b> · <a href="examples/07_canvas_brush_edit.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/08_cross_app_smart_align.gif" width="100%" alt="08 Cross-App Smart Align" /><br/>
      <sub><b>08 · Layered Export & Smart Alignment HUD</b> · <a href="examples/08_cross_app_smart_align.swift">Source</a></sub>
    </td>
  </tr>
</table>

## Screenshot walkthrough

用截图制作演示时，打开本地 [分镜编辑器](scripts/editor.html)，选择截图，点击想放大的位置，再调整标题、时长和顺序。把导出的 `shots.json` 放在截图旁。中文标题会尝试系统字体，请在预览中确认字形。

For a silent MP4 with camera moves and focus rings, use Python 3.10+ in a virtual environment. The optional packages supply Pillow and FFmpeg on supported platforms. The original Swift examples still need only macOS Command Line Tools.

```sh
python -m pip install -r requirements.txt
python scripts/screens.py examples/desk.json --preview
python scripts/screens.py examples/desk.json
```

Open `output/desk.png` to inspect the wide view, focus ring and close-up for each scene. The [example](examples/desk.json) uses stills from the bundled brush demo. The exporter decodes and checks all 426 frames of `output/desk.mp4` before replacing any previous export. For sharp text, use full-resolution screenshots for your own project.

Open [scripts/editor.html](scripts/editor.html) **from your local checkout** to select images and save your own shot list. Substitute the path to that JSON for `examples/desk.json` above. The browser keeps your images local. [Configuration and CLI options](TIMELINE.md#screenshot-workflow) include a terminal-only workflow.

## Render your first clip

Use macOS 13+ and Xcode Command Line Tools. Run these commands from the repository root. No third-party packages are required.

```sh
mkdir -p output
swiftc -target "$(uname -m)-apple-macos13.0" -O core/DemoEngine.swift examples/00_minimal_starter.swift -o output/starter
./output/starter --preview
./output/starter
./output/starter --verify output/00_minimal_starter.mp4
```

The preview draws eight frames. The default run encodes an MP4. The verifier reads back the encoded video and saves a second contact sheet for visual inspection.

## Adapt a scene

```sh
swiftc -target "$(uname -m)-apple-macos13.0" -O core/DemoEngine.swift examples/07_canvas_brush_edit.swift -o output/brush
./output/brush --preview
./output/brush
./output/brush --verify output/07_canvas_brush_edit.mp4
```

Replace the two registered desk photos in `assets/` with cleared artwork, then adjust the mask coordinates and camera targets. Each full example writes its GIF to `demos/` and the 60 fps MP4 to `output/`. GIFs use a lower frame rate for the web. Audio consists of synthesized interface effects.

See [the Swift guide](GUIDE.md) for a real screenshot overlay, audio verification and fallback encoding. Use `--720p` for a smaller render or `--png-seq` to export individual frames. The [shared engine](core/DemoEngine.swift) handles framing, type, compositing, encoding and verification.

## Use as an agent skill

```sh
git clone https://github.com/Alexaaaocc/no-more-screen-recording.git ~/.agents/skills/no-more-screen-recording
```

[MIT license](LICENSE)
