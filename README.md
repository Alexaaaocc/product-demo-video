# Product demo video

**Fix the click. Keep the take.** Reuse screenshots, capture a browser action or keep the good parts of a rough recording. Change the target, timing or zoom in an editable shot list and export one scene or the whole walkthrough.

点错了、等太久、鼠标没跟上？保留可用画面，在分镜里改落点和时间。支持中文标题、自动跟随、可选点击音效和单镜重导。原录屏的声音不会导入。

[Offline editor](scripts/editor.html) · [Browser capture and recording cuts](TIMELINE.md) · [Native Swift](#render-your-first-clip) · [Agent guide](SKILL.md)

## Rebuild a web interface in code

For a web product, [extract UI layers](WEB-UI.md) from the rendered page. The optional Node.js tool groups nested controls, records text and SVG geometry, and produces a small list of camera targets. Open the offline HTML to compare the reconstruction against the original. No screenshot is used as the reconstructed background.

网页代码重构支持 DOM、CSS、文字和基础 SVG。先看控件清单，再按需读取图层。图片和画布需要另外补素材，当前输出是静态界面。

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
      <img src="demos/01_kinetic_brand_launch.gif" width="100%" alt="01 Kinetic Brand Launch" /><br/>
      <sub><b>01 · Kinetic Brand Launch</b> · <a href="examples/01_kinetic_brand_launch.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="demos/02_layered_3d_lift.gif" width="100%" alt="02 Layered 3D Lift" /><br/>
      <sub><b>02 · Exploded layer view</b> · <a href="examples/02_layered_3d_lift.swift">Source</a></sub>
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
git clone https://github.com/Alexaaaocc/product-demo-video.git ~/.agents/skills/product-demo-video
```

[MIT license](LICENSE)
