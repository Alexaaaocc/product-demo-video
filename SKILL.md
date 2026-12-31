---
name: no-more-screen-recording
description: >-
  再也不用录屏啦 — Create crisp 1080p60 product walkthrough videos by asking the
  user for 1–3 reference screenshots (or a rough recording) and reconstructing
  clean, editable UI animations in native macOS Swift or repairing captures via
  cross-platform Python. Never assumes browser, login, screenshot, or
  screen-recording permissions.
---

# 再也不用录屏啦（no-more-screen-recording）

告别模糊掉帧、点错重录与弹窗抢镜。先向用户要 **1–3 张参考截图 + 操作描述**（或直接接收用户录屏），把落点、时机、状态变化与连续运镜放进可编辑代码时间线，改一个参数即可无损重放。

## 路径路由（按需加载，不加载无关上下文）

| 场景与输入 | 读取指南 | 产出 |
| --- | --- | --- |
| **精简代码重构交互 / 自定义动效 / 立体声 Foley**（macOS） | [references/swift-workflow.md](references/swift-workflow.md) | 1080p60 H.264 MP4 + 44.1kHz WAV/AAC + GIF |
| **真实截图讲解 / 密集后台表单 / 粗录屏修补 / 非 macOS** | [references/screenshot-workflow.md](references/screenshot-workflow.md) | 跨平台 H.264 MP4（支持高亮框、副标题、中文自动字体、单镜重导） |
| **用户已提供本地 `ui.json` 网页图层**（可选） | [WEB-UI.md](WEB-UI.md) · [core/WebUIScene.swift](core/WebUIScene.swift) | Swift 原生解码渲染指定组件，缺失素材显式报错 |

> 仅加载命中的那一份指南；走截图/录屏路径时不要加载 Swift 模板表，走 Swift 路径时不要加载 Python 细节。

## 跨路径底线（权限、诚实与隐私）

1. **向用户要输入，绝不越权**：不假设 AI 拥有打开产品、登录账号、自动截图或系统录屏权限。缺少参考画面时，先礼貌向用户要 1–3 张截图或现有录屏；仅当用户明确表示无需截图时，才按极简概念界面重构并标注。
2. **克制与边界**：演示界面必须干净整洁，剔除登录弹窗、广告角标、无关头像和私密数据（账号、Token、本地路径）。密集表格或复杂后台不要硬手绘假 UI，改用真实截图叠加（`09_screenshot_overlay.swift`）或截图时间线。
3. **不伪造未发生的结果**：真实截图/录屏修补不得编造未出现的状态；代码重构场景使用单一真源时间常量驱动点击、状态、相机与音效同步移动。
4. **运镜连续、画面纯净**：同区操作保留缩放，跨区平滑平移，点击前后相机与鼠标不重置；Swift 演示默认不加多余大字标题、步骤编号、进度条或编辑器面板。

## 必过双门禁验收

- **Gate 1 · 快速预览**：正式渲染前必须先导出预览图（Swift `--preview` / Python `--preview`）并目检——确认排版干净、中文无缺字、鼠标落点与高亮框准确、缩放不裁切。
- **Gate 2 · 成片回读**：正式导出后必须回读实际编码产物（Swift `--verify` 校验分辨率/帧率/时长/音画 ≤150ms 对齐/非黑帧；Python 逐帧 `showinfo` 校验并原子替换）。
- **诚实汇报**：交付 MP4、可编辑源码/JSON 与回读预览图，明确区分「静态预览」「已验成片」与「跳过项」（如沙盒拦截 VideoToolbox 时按指南降级并说明）。
