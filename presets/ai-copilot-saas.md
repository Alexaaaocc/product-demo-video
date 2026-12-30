# Preset A: AI Copilot & SaaS Workbench (`ai-copilot-saas`)

Use this optional preset when building demos for AI workspaces, chat-to-artifact generators, or multi-modal SaaS dashboards (when the user has not provided custom screenshots).

## Visual Tokens
- `<CanvasBg>`: Linear gradient `#EEF4FF -> #F6F8FC -> #ECF1F9`
- `<WindowFill>`: `#FFFFFF` (`alpha: 0.98`, corner radius `26pt`, border `#CBD5E1`)
- `<AccentHex>`: `#0F172A` (primary CTA pill) + `#3B82F6` (focus border & click ripple)
- `<NavigationTabs>`: `Visual | Motion [Beta] | Diagram | Data` (gliding white pill `radius: 16pt` over soft ice-blue fade track)
- `<ActionToolbar>`: Bottom-right parameter trigger (`16:9 · 1080p · 10s ⌄`) + morphing submit pill (`↑` ↔ `✦ 260 ↑` → `Queued ✓`)

## Recommended Archetypes & Pacing
- Pair with `examples/03_workbench_param_flow.swift`.
- Keep typing under `0.85s` and zoom `CameraRig` to `1.50×–1.60×` during parameter popover interaction so slider ticks and live counter deltas read effortlessly on mobile feeds.
