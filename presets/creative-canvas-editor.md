# Preset B: Creative Canvas & Visual Editor (`creative-canvas-editor`)

Use this optional preset for image editors, vector design tools, industrial rendering tools, or presentation slide editors.

## Visual Tokens
- `<CanvasBg>`: Neutral gallery gray `#F4F5F8`
- `<ToolbarPill>`: Floating top pill `height: 54pt`, `radius: 27pt`, shadow `blur: 20, sy: 6, alpha: 0.07`
- `<SelectionChrome>`: `#2563EB` `2.0pt` bounding stroke + `10×10pt` white corner/midpoint handles
- `<BrushMaskColor>`: Translucent electric violet `rgba(124, 58, 237, 0.46)` (`lineCap: .round`, `lineWidth: 96..120pt`)
- `<SmartGuideColor>`: Crisp magenta `#DB2777` dashed `1.6pt` `[5, 4]` + dark monospace HUD pill `rgba(15, 23, 42, 0.92)` with emerald `#6EE7B7` `✓ Snap` confirmation

## Recommended Archetypes
- In-place region redraw: `examples/07_canvas_brush_edit.swift`
- Eyedropper / palette extraction: `examples/04_smart_inspector_tune.swift`
- Cross-app layered slide/canvas export: `examples/08_cross_app_smart_align.swift`
