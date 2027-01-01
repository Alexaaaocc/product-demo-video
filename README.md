# No More Screen Recording

<p>
  <strong>English</strong> · <a href="README.zh-CN.md">中文</a>
</p>

**Share 1–3 screenshots or a rough recording. Reconstruct a crisp 1080p60 product demo in code.** Ask the user for reference screenshots and the desired flow, strip popups and clutter, and render a deterministic native macOS Swift walkthrough with editable camera follow, Bezier pointer trajectories, and 44.1 kHz stereo Foley — or patch an existing recording without re-shooting. Never assumes browser, login, screenshot, or screen-recording permissions.

[Agent skill](SKILL.md) · [Swift workflow](references/swift-workflow.md) · [Screenshot & recording workflow](references/screenshot-workflow.md) · [Optional local ui.json](WEB-UI.md)

## Primary workflow: Reference screenshots → clean code reconstruction

Ask the user for **1–3 reference screenshots** (or a rough recording) and the **2–4 interactions** they want to demonstrate. Extract only real visual tokens (colors, typography, layout skeleton, key copy), strip login modals, ads, and redundant chrome, and reconstruct the interactive flow in native macOS Swift on [core/DemoEngine.swift](core/DemoEngine.swift). If the user already has a rough recording or finished screenshot sequence, use the patching workflow below.

## Optional: Local `ui.json` layer extraction

When you already run Node.js 20+ and Playwright locally (or receive a `ui.json` file), [WEB-UI.md](WEB-UI.md) extracts DOM boxes, CSS styles, text runs, and SVG geometry into an offline scene that [core/WebUIScene.swift](core/WebUIScene.swift) decodes and renders natively. Images and canvases remain explicit placeholders rather than full-page screenshot backgrounds.

## Try a retake

From a local checkout with Python 3.10+ in a virtual environment, run:

```sh
python -m pip install -r requirements.txt
python scripts/screens.py examples/retake.json --preview
python scripts/screens.py examples/retake.json
```

Open `output/retake.mp4`. Change `click` in [examples/retake.json](examples/retake.json) from `0.48` to `0.72` and rerun — the same two images now switch later. Use `--scene 1` for a single-shot export. With `uv`, `uv run scripts/screens.py examples/retake.json` resolves dependencies inline.

## Eight Swift motion studies

These concept scenes demonstrate custom UI motion with simulated product states. Each GIF links to its Swift source below.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/01_kinetic_brand_launch.gif" width="100%" alt="01 Kinetic Brand Launch" /><br/>
      <sub><b>01 · Kinetic Brand Launch</b> · <a href="examples/01_kinetic_brand_launch.swift">Source</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/02_layered_3d_lift.gif" width="100%" alt="02 Layered 3D Lift" /><br/>
      <sub><b>02 · Exploded Layer View</b> · <a href="examples/02_layered_3d_lift.swift">Source</a></sub>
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

To build a walkthrough from screenshots, open the local [storyboard editor](scripts/editor.html), pick your screenshots, click the focus regions to zoom into, adjust captions, duration, and order, and save `shots.json` next to your images.

For a silent MP4 with camera moves and focus rings, use Python 3.10+ in a virtual environment (optional packages provide Pillow and FFmpeg; the native Swift examples only need macOS Command Line Tools):

```sh
python -m pip install -r requirements.txt
python scripts/screens.py examples/desk.json --preview
python scripts/screens.py examples/desk.json
```

Open `output/desk.png` to inspect the wide view, focus ring, and close-up for each scene. The [example](examples/desk.json) uses stills from the bundled brush demo, and the exporter decodes and checks all 426 frames of `output/desk.mp4` before replacing any previous export. See [TIMELINE.md](TIMELINE.md#screenshot-workflow) for the terminal-only workflow and CLI options.

## Render your first clip (macOS Swift)

Requires macOS 13+ and Xcode Command Line Tools. No third-party packages are needed.

```sh
mkdir -p output
swiftc -target "$(uname -m)-apple-macos13.0" -O core/DemoEngine.swift examples/00_minimal_starter.swift -o output/starter
./output/starter --preview
./output/starter
./output/starter --verify output/00_minimal_starter.mp4
```

`--preview` renders an eight-frame contact sheet. The default run encodes the 60 fps MP4. `--verify` decodes the encoded MP4 back and saves a verification contact sheet for visual inspection.

## Adapt a scene

```sh
swiftc -target "$(uname -m)-apple-macos13.0" -O core/DemoEngine.swift examples/07_canvas_brush_edit.swift -o output/brush
./output/brush --preview
./output/brush
./output/brush --verify output/07_canvas_brush_edit.mp4
```

Replace the two registered desk photos in `assets/` with cleared artwork, then adjust the mask coordinates and camera targets. See [GUIDE.md](GUIDE.md) for real screenshot overlays, audio verification, `--720p`, and `--png-seq` frame exports.

## Use as an agent skill

```sh
git clone https://github.com/Alexaaaocc/no-more-screen-recording.git ~/.agents/skills/no-more-screen-recording
```

[MIT license](LICENSE)
