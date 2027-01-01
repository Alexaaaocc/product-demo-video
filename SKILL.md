---
name: no-more-screen-recording
description: >-
  Create crisp 1080p60 product walkthrough videos by asking the user for 1–3
  reference screenshots (or a rough recording) and reconstructing clean,
  editable UI animations in native macOS Swift or repairing captures via
  cross-platform Python. Never assumes browser, login, screenshot, or
  screen-recording permissions. 再也不用录屏啦、产品演示视频、截图转演示、录屏修补、Swift 60fps 动效。
---

# No More Screen Recording

Replace blurry, mistimed screen recordings with deterministic, code-driven 1080p60 product walkthroughs. Ask the user for **1–3 reference screenshots + the operation flow** (or accept an existing rough recording), then encode clicks, state transitions, and continuous camera moves into an editable timeline.

## Route by input (load only what applies)

| Scenario & input | Reference guide | Output |
| --- | --- | --- |
| **Clean code-reconstructed UI / custom motion / stereo Foley** (macOS) | [references/swift-workflow.md](references/swift-workflow.md) | 1080p60 H.264 MP4 + 44.1 kHz WAV/AAC + GIF |
| **Real screenshot walkthrough / dense admin forms / rough recording repair / non-macOS** | [references/screenshot-workflow.md](references/screenshot-workflow.md) | Cross-platform H.264 MP4 (callouts, captions, CJK font fallback, single-shot re-export) |
| **User-supplied local `ui.json` web layers** (optional) | [WEB-UI.md](WEB-UI.md) · [core/WebUIScene.swift](core/WebUIScene.swift) | Native Swift decoded component render with explicit missing-asset errors |

> Load only the matching guide. Do not load the Swift template catalog for screenshot/recording jobs, and do not load Python details for Swift jobs.

## Cross-path rules (permissions, honesty, privacy)

1. **Ask for inputs; never assume host access.** Do not assume the agent can open apps, log in, take screenshots, or record the screen. When reference visuals are missing, politely ask the user for 1–3 screenshots or an existing recording. Only build a minimal concept UI when the user explicitly opts out of providing screenshots, and label it clearly.
2. **Keep frames clean and private.** Strip login modals, ad badges, stray avatars, and private data (emails, tokens, local paths). Do not hand-draw fake dense tables or complex dashboards — use a real screenshot overlay (`09_screenshot_overlay.swift`) or the screenshot timeline instead.
3. **Never fabricate unseen results.** Do not invent states that did not occur when patching real screenshots/recordings. In Swift reconstructions, drive clicks, state changes, camera moves, and Foley from a single source of timing constants.
4. **Continuous camera, uncluttered canvas.** Keep zoom across same-region interactions, pan smoothly across regions, and avoid resetting the camera or cursor between clicks. Omit unnecessary title banners, step counters, progress bars, or editor chrome by default.

## Mandatory two-gate verification

- **Gate 1 · Preview check:** Export a preview contact sheet (`--preview`) before final encoding and inspect it visually for clean layout, intact CJK glyphs, accurate pointer/callout placement, and safe framing.
- **Gate 2 · Decoded read-back:** After encoding, read back the actual MP4 (`--verify` for Swift to check resolution, fps, duration, ≤150 ms A/V sync, and non-black frames; frame-by-frame `showinfo` check with atomic replace for Python).
- **Honest delivery:** Deliver the MP4, editable source/JSON, and verification contact sheet, clearly distinguishing previews, verified outputs, and any skipped checks or fallback paths.
