# Preset C: DevTools & Parametric Node Workflow (`node-workflow-builder`)

Use this optional preset for workflow automation builders, ETL/data pipelines, shader graphs, or cloud architecture visualizers.

## Visual Tokens
- `<DarkThemeCanvas>`: `#0D111A` with `36pt` dot-matrix grid `rgba(255, 255, 255, 0.07)`
- `<LightThemeCanvas>`: `#F7F9FC` with `36pt` dot-matrix grid `rgba(15, 23, 42, 0.07)`
- `<NodeCard>`: `260×136pt`, `radius: 18pt`, semantic port badges (`#38BDF8` Source, `#A855F7` Compute, `#10B981` Output)
- `<ConnectorCurve>`: Cubic Bezier horizontal-tangent `2.5pt` stroke with subtle outer glow (`blur: 8pt`) + live midpoint latency/throughput pill

## Recommended Archetypes
- Live node dragging & theme switch: `examples/05_parametric_node_graph.swift`
- 34° isometric system architecture breakdown: `examples/02_layered_3d_lift.swift`
