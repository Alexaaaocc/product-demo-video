# Product demos from screenshots or Swift

Eight runnable studies of product interactions, from a brush stroke that replaces a plant with a lamp to a loupe that samples colors from a coastal scene.

用 Swift 绘制界面、控制镜头和指针，逐帧输出 1080p60 产品演示。每条动图都附有对应的源代码，界面和素材均为演示用途。

[**Use your screenshots**](#screenshot-walkthrough) · [Swift starter](#render-your-first-clip) · [Rendering guide](GUIDE.md) · [Agent instructions](SKILL.md)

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

用截图制作演示时，打开本地 [分镜编辑器](scripts/editor.html)，选择截图，点击想放大的位置，再调整标题、时长和顺序。把导出的 `shots.json` 放在截图旁。中文标题需要指定支持中文的本地字体文件。

For a silent MP4 with camera moves and focus rings, use Python 3.10+ in a virtual environment. The optional packages supply Pillow and FFmpeg on supported platforms. The original Swift examples still need only macOS Command Line Tools.

```sh
python -m pip install -r requirements.txt
python scripts/screens.py examples/desk.json --preview
python scripts/screens.py examples/desk.json
```

Open `output/desk.png` to inspect the wide view, focus ring and close-up for each scene. The [example](examples/desk.json) uses stills from the bundled brush demo. The exporter decodes and checks all 426 frames of `output/desk.mp4` before replacing any previous export. For sharp text, use full-resolution screenshots for your own project.

Open [scripts/editor.html](scripts/editor.html) **from your local checkout** to select images and save your own shot list. Substitute the path to that JSON for `examples/desk.json` above. The browser keeps your images local. [Configuration and CLI options](GUIDE.md#screenshot-workflow) include a terminal-only workflow.

## Render your first clip

Use macOS 13+ and Xcode Command Line Tools. Run these commands from the repository root. No third-party packages are required.

```sh
mkdir -p output
swiftc -O core/DemoEngine.swift examples/00_minimal_starter.swift -o output/starter
./output/starter --preview
./output/starter
./output/starter --verify output/00_minimal_starter.mp4
```

The preview draws eight frames. The default run encodes an MP4. The verifier reads back the encoded video and saves a second contact sheet for visual inspection.

## Adapt a scene

```sh
swiftc -O core/DemoEngine.swift examples/07_canvas_brush_edit.swift -o output/brush
./output/brush --preview
./output/brush
./output/brush --verify output/07_canvas_brush_edit.mp4
```

Replace the two registered desk photos in `assets/` with cleared artwork, then adjust the mask coordinates and camera targets. Each full example writes its GIF to `demos/` and the 60 fps MP4 to `output/`. GIFs use a lower frame rate for the web. Audio consists of synthesized interface effects.

Use `--720p` for a smaller render or `--png-seq` to export individual frames. The [shared engine](core/DemoEngine.swift) handles framing, type, compositing, encoding and verification.

## Use as an agent skill

```sh
git clone https://github.com/Alexaaaocc/product-demo-video.git ~/.agents/skills/product-demo-video
```

[MIT license](LICENSE)
