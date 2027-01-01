# 再也不用录屏啦（No More Screen Recording）

<p>
  <a href="README.md">English</a> · <strong>中文</strong>
</p>

**给 AI 1–3 张截图或一段粗录屏，用代码重构 1080p60 丝滑产品演示。** 告别模糊掉帧、点错重录与弹窗抢镜：向用户收集参考截图与操作步骤，去掉多余弹窗与杂讯，用 macOS 原生 Swift 重构可编辑的连续运镜、贝塞尔指针轨迹与 44.1 kHz 立体声 Foley；如果已有录屏，也能直接切片修补。不假设 AI 拥有浏览器登录、自动截图或系统录屏权限。

[Agent Skill](SKILL.md) · [Swift 工作流](references/swift-workflow.md) · [截图与录屏修补](references/screenshot-workflow.md) · [可选本地 ui.json 提取](WEB-UI.md)

## 默认主线：参考截图 → 干净代码重构

向用户要 **1–3 张参考截图**（或一段粗录屏）以及想演示的 **2–4 个操作步骤**。仅提取真实视觉特征（配色、字体层级、版面骨架与关键文案），剔除登录弹窗、广告角标和冗余边框，基于 [core/DemoEngine.swift](core/DemoEngine.swift) 用原生 Swift 重构交互过程。如果用户已有粗录屏或成品截图序列，再走下方的修补时间线。

## 可选：本地 `ui.json` 图层提取

如果本地已安装 Node.js 20+ 和 Playwright（或已拿到 `ui.json`），可通过 [WEB-UI.md](WEB-UI.md) 将 DOM 盒模型、CSS 样式、文本段与 SVG 路径提取为离线场景，由 [core/WebUIScene.swift](core/WebUIScene.swift) 原生解码渲染。图片与画布以显式占位处理，不铺整页截图背景。

## 快速体验局部重拍（Python）

在 Python 3.10+ 虚拟环境中运行：

```sh
python -m pip install -r requirements.txt
python scripts/screens.py examples/retake.json --preview
python scripts/screens.py examples/retake.json
```

打开 `output/retake.mp4`。把 [examples/retake.json](examples/retake.json) 里的 `click` 从 `0.48` 改到 `0.72` 再跑一遍，两张图的切换时机就会跟着延后。加 `--scene 1` 可单镜重导；使用 `uv` 时可直接运行 `uv run scripts/screens.py examples/retake.json`。

## 八大 Swift 动效原型

以下概念场景演示了模拟产品状态下的自定义 UI 动效，点击每张图下方的源码链接即可查看对应 `.swift` 实现。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/01_kinetic_brand_launch.gif" width="100%" alt="01 品牌动态开场" /><br/>
      <sub><b>01 · 品牌动态开场</b> · <a href="examples/01_kinetic_brand_launch.swift">源码</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/02_layered_3d_lift.gif" width="100%" alt="02 3D 分层展开" /><br/>
      <sub><b>02 · 3D 分层展开</b> · <a href="examples/02_layered_3d_lift.swift">源码</a></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/03_workbench_param_flow.gif" width="100%" alt="03 工作台与滑块跟随运镜" /><br/>
      <sub><b>03 · 工作台与滑块跟随运镜</b> · <a href="examples/03_workbench_param_flow.swift">源码</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/04_smart_inspector_tune.gif" width="100%" alt="04 实时取色放大镜与检视面板" /><br/>
      <sub><b>04 · 实时取色放大镜与检视面板</b> · <a href="examples/04_smart_inspector_tune.swift">源码</a></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/05_parametric_node_graph.gif" width="100%" alt="05 参数化节点流与贝塞尔连线" /><br/>
      <sub><b>05 · 参数化节点流与贝塞尔连线</b> · <a href="examples/05_parametric_node_graph.swift">源码</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/06_shared_element_gallery.gif" width="100%" alt="06 多风格画廊与共享元素灯箱" /><br/>
      <sub><b>06 · 多风格画廊与共享元素灯箱</b> · <a href="examples/06_shared_element_gallery.swift">源码</a></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/07_canvas_brush_edit.gif" width="100%" alt="07 画笔蒙版选区与原地提示词编辑" /><br/>
      <sub><b>07 · 画笔蒙版选区与原地提示词编辑</b> · <a href="examples/07_canvas_brush_edit.swift">源码</a></sub>
    </td>
    <td width="50%" align="center">
      <img src="https://raw.githubusercontent.com/Alexaaaocc/no-more-screen-recording/13f89d5/demos/08_cross_app_smart_align.gif" width="100%" alt="08 分层导出与智能对齐标尺" /><br/>
      <sub><b>08 · 分层导出与智能对齐标尺</b> · <a href="examples/08_cross_app_smart_align.swift">源码</a></sub>
    </td>
  </tr>
</table>

## 用截图制作演示

打开本地 [分镜编辑器](scripts/editor.html)，选择截图、点击想放大的焦点位置，调整标题、时长和顺序，把导出的 `shots.json` 放在截图同目录即可。中文标题会自动尝试系统字体，请在预览中确认字形。

```sh
python -m pip install -r requirements.txt
python scripts/screens.py examples/desk.json --preview
python scripts/screens.py examples/desk.json
```

打开 `output/desk.png` 检查每个镜头的全景、焦点环与特写。导出器会逐帧解码校验 `output/desk.mp4` 后再覆盖旧文件。纯命令行流程与参数见 [TIMELINE.md](TIMELINE.md#screenshot-workflow)。

## 在 macOS 上渲染第一条 Swift 演示

需要 macOS 13+ 与 Xcode Command Line Tools，无需第三方依赖：

```sh
mkdir -p output
swiftc -target "$(uname -m)-apple-macos13.0" -O core/DemoEngine.swift examples/00_minimal_starter.swift -o output/starter
./output/starter --preview
./output/starter
./output/starter --verify output/00_minimal_starter.mp4
```

`--preview` 输出 8 帧快速预览图；默认运行编码 60 fps MP4；`--verify` 回读编码后的成片并生成二次验收图。

## 复用并改造现有场景

```sh
swiftc -target "$(uname -m)-apple-macos13.0" -O core/DemoEngine.swift examples/07_canvas_brush_edit.swift -o output/brush
./output/brush --preview
./output/brush
./output/brush --verify output/07_canvas_brush_edit.mp4
```

将 `assets/` 中的示例图替换为你自己的清晰素材，再微调蒙版坐标与运镜目标点即可。真实截图叠加、音频校验、`--720p` 与 `--png-seq` 导出见 [GUIDE.md](GUIDE.md)。

## 作为 Agent Skill 安装

```sh
git clone https://github.com/Alexaaaocc/no-more-screen-recording.git ~/.agents/skills/no-more-screen-recording
```

[MIT 协议](LICENSE)
