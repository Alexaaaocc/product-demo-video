import Foundation
import CoreGraphics
import AppKit

private let W = 1920, H = 1080

func drawConnector(_ ctx: CGContext, from a: CGPoint, to b: CGPoint, color: CGColor) {
    ctx.saveGState(); ctx.setStrokeColor(color); ctx.setLineWidth(3.0); ctx.setLineCap(.round)
    let midX = (a.x + b.x) * 0.5
    ctx.move(to: a)
    ctx.addCurve(to: b, control1: CGPoint(x: midX, y: a.y), control2: CGPoint(x: midX, y: b.y))
    ctx.strokePath()
    // Arrowhead
    ctx.setFillColor(color)
    let arr = CGMutablePath()
    arr.move(to: b); arr.addLine(to: CGPoint(x: b.x - 12, y: b.y - 6)); arr.addLine(to: CGPoint(x: b.x - 12, y: b.y + 6)); arr.closeSubpath()
    ctx.addPath(arr); ctx.fillPath(); ctx.restoreGState()
}

let themePill1 = CGRect(x: 960 - 154, y: 74, width: 146, height: 42)
let themePill2 = CGRect(x: 960 + 8,   y: 74, width: 146, height: 42)

func drawFrame(_ ctx: CGContext, t: Double) {
    // Blueprint dot-grid canvas
    ctx.setFillColor(rgba(248, 250, 252, 1.0)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
    ctx.setFillColor(rgba(203, 213, 225, 0.55))
    for gx in stride(from: 24, to: W, by: 36) {
        for gy in stride(from: 24, to: H, by: 36) {
            ctx.fillEllipse(in: CGRect(x: gx - 1, y: gy - 1, width: 2, height: 2))
        }
    }

    // Theme morph: Slate Blue -> Emerald Teal -> back to Slate Blue at loop end!
    let themeP = t < 3.80 ? easeInOutCubic(prog(t, 0.65, 1.05)) : 1.0 - easeInOutCubic(prog(t, 4.15, 4.70))
    // Node drag: Process node moves from y=420 -> y=560 (snaps cleanly to alignment!) -> returns smoothly
    let dragP = t < 3.50 ? easeInOutCubic(prog(t, 1.60, 2.55)) : 1.0 - easeInOutCubic(prog(t, 3.80, 4.65))

    // Top Floating Theme Switcher Toolbar
    let tbR = CGRect(x: 960 - 170, y: 64, width: 340, height: 62)
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 22, color: rgba(15, 23, 42, 0.08))
    ctx.addPath(rrect(tbR, 18)); ctx.setFillColor(rgba(255, 255, 255, 1.0)); ctx.fillPath(); ctx.restoreGState()
    ctx.setStrokeColor(rgba(226, 232, 240, 0.9)); ctx.setLineWidth(1.2); ctx.addPath(rrect(tbR, 18)); ctx.strokePath()

    let actPill = CGRect(x: lerpCG(themePill1.minX, themePill2.minX, themeP), y: 74, width: 146, height: 42)
    ctx.addPath(rrect(actPill, 12)); ctx.setFillColor(mixColor((239,246,255), (236,253,245), themeP)); ctx.fillPath()
    drawOpticalText(ctx, "●  Ocean Blue", x: themePill1.midX, cy: themePill1.midY, font: makeFont(14.5, .semibold), color: rgba(37, 99, 235, 1.0), align: .center)
    drawOpticalText(ctx, "●  Emerald",    x: themePill2.midX, cy: themePill2.midY, font: makeFont(14.5, .semibold), color: rgba(5, 150, 105, 1.0), align: .center)

    // 4 Nodes (Node 1 "Process" moves live at 60fps!)
    let n0 = CGRect(x: 240, y: 500, width: 260, height: 120)
    let n1Y = lerpCG(390, 500, dragP) // snaps horizontally to align with n0 & n3 at y=500!
    let n1 = CGRect(x: 680, y: n1Y, width: 280, height: 120)
    let n2 = CGRect(x: 1140, y: 360, width: 260, height: 120)
    let n3 = CGRect(x: 1140, y: 640, width: 260, height: 120)
    let n4 = CGRect(x: 1520, y: 500, width: 200, height: 120)

    // Smart Red Alignment Snap Guide when n1 aligns with n0/n4 at y=500!
    if abs(n1.midY - n0.midY) < 4.0 && dragP > 0.5 {
        ctx.saveGState(); ctx.setStrokeColor(rgba(239, 68, 68, 0.78)); ctx.setLineWidth(1.5); ctx.setLineDash(phase: 0, lengths: [6, 4])
        ctx.move(to: CGPoint(x: 160, y: n0.midY)); ctx.addLine(to: CGPoint(x: 1760, y: n0.midY)); ctx.strokePath(); ctx.restoreGState()
    }

    // Live Auto-Routed Bezier Connectors
    let lineCol = mixColor((100,116,139), (16,185,129), themeP)
    drawConnector(ctx, from: CGPoint(x: n0.maxX, y: n0.midY), to: CGPoint(x: n1.minX, y: n1.midY), color: lineCol)
    drawConnector(ctx, from: CGPoint(x: n1.maxX, y: n1.midY), to: CGPoint(x: n2.minX, y: n2.midY), color: lineCol)
    drawConnector(ctx, from: CGPoint(x: n1.maxX, y: n1.midY), to: CGPoint(x: n3.minX, y: n3.midY), color: lineCol)
    drawConnector(ctx, from: CGPoint(x: n2.maxX, y: n2.midY), to: CGPoint(x: n4.minX, y: n4.midY), color: lineCol)
    drawConnector(ctx, from: CGPoint(x: n3.maxX, y: n3.midY), to: CGPoint(x: n4.minX, y: n4.midY), color: lineCol)

    // Draw Nodes
    let nodes: [(CGRect, String, String, Bool)] = [
        (n0, "01 · Source", "Raw Data Stream", false),
        (n1, "02 · Process", "Vector Transform", true),
        (n2, "03A · Render", "60fps CoreGraphics", false),
        (n3, "03B · Audit", "Visual Gate Check", false),
        (n4, "04 · Export", "MP4 + GIF", false),
    ]
    let accent = mixColor((37,99,235), (5,150,105), themeP)
    let tintBg = mixColor((239,246,255), (236,253,245), themeP)

    for (r, tag, title, isDragged) in nodes {
        let activeDrag = isDragged && t >= 1.55 && t <= 3.10
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: activeDrag ? -16 : -8), blur: activeDrag ? 30 : 18, color: rgba(15, 23, 42, activeDrag ? 0.14 : 0.07))
        ctx.addPath(rrect(r, 18)); ctx.setFillColor(rgba(255, 255, 255, 1.0)); ctx.fillPath(); ctx.restoreGState()
        ctx.setStrokeColor(activeDrag ? accent : rgba(203, 213, 225, 0.95)); ctx.setLineWidth(activeDrag ? 2.4 : 1.4); ctx.addPath(rrect(r, 18)); ctx.strokePath()
        // Top tag pill
        let pr = CGRect(x: r.minX + 18, y: r.minY + 18, width: 124, height: 26)
        ctx.addPath(rrect(pr, 8)); ctx.setFillColor(tintBg); ctx.fillPath()
        drawOpticalText(ctx, tag, x: pr.midX, cy: pr.midY, font: makeFont(12.5, .semibold), color: accent, align: .center)
        drawOpticalText(ctx, title, x: r.minX + 20, cy: r.maxY - 36, font: makeFont(18, .semibold), color: rgba(15, 23, 42, 1.0))
    }

    // Live Coordinate HUD below dragged node
    if t >= 1.55 && t <= 3.15 {
        let hudR = CGRect(x: n1.midX - 88, y: n1.maxY + 14, width: 176, height: 34)
        ctx.addPath(rrect(hudR, 10)); ctx.setFillColor(rgba(15, 23, 42, 0.92)); ctx.fillPath()
        drawOpticalText(ctx, "X: \(Int(n1.minX))   Y: \(Int(n1.minY))", x: hudR.midX, cy: hudR.midY, font: makeFont(13.5, .semibold), color: rgba(255, 255, 255, 1.0), align: .center)
    }

    // Cursor choreography
    let ptStart = CGPoint(x: 960, y: 240)
    let ptTheme = CGPoint(x: themePill2.midX, y: themePill2.midY)
    let ptN1Start = CGPoint(x: n1.midX, y: 390 + 60)
    let ptN1Cur   = CGPoint(x: n1.midX, y: n1.midY)
    let cPos: CGPoint
    if t < 0.65 { cPos = quadBezier(ptStart, CGPoint(x: 1080, y: 180), ptTheme, easeInOutCubic(prog(t, 0.12, 0.62))) }
    else if t < 1.60 { cPos = quadBezier(ptTheme, CGPoint(x: 980, y: 260), ptN1Start, easeInOutCubic(prog(t, 0.90, 1.56))) }
    else if t < 3.10 { cPos = ptN1Cur }
    else { cPos = quadBezier(ptN1Cur, CGPoint(x: 900, y: 340), ptStart, easeInOutCubic(prog(t, 3.10, 4.65))) }

    let pressing = (t >= 1.60 && t <= 2.60) ? 0.85 : 0.0
    drawCursor(ctx, at: cPos, dip: pressing, clickTimes: [0.65, 1.60], t: t)
}

@main
enum NodeGraph {
    static func main() {
        let timeline = BeatTimeline(duration: 5, fps: 60, beats: [
            Beat("Select a theme", 0.12, 1.05),
            Beat("Move the process node", 1.60, 2.55),
            Beat("Inspect alignment", 2.55, 3.10),
            Beat("Reset", 3.8, 4.7)
        ])
        let camera = CameraRig([
            CameraKeyframe(t: 0, cx: 960, cy: 540, zoom: 1),
            CameraKeyframe(t: 0.62, cx: 983, cy: 350, zoom: 1.5),
            CameraKeyframe(t: 1.60, cx: 840, cy: 464, zoom: 1.74),
            CameraKeyframe(t: 2.55, cx: 840, cy: 555, zoom: 1.74),
            CameraKeyframe(t: 2.98, cx: 840, cy: 555, zoom: 1.74),
            CameraKeyframe(t: 3.76, cx: 960, cy: 540, zoom: 1)
        ])
        DemoRenderer.run(title: "05_parametric_node_graph", timeline: timeline,
                         outMP4: "output/05_parametric_node_graph.mp4", outGIF: "demos/05_parametric_node_graph.gif",
                         foleyEvents: [.click(0.65), .click(1.6), .softTick(2.55)]) { ctx, t in
            camera.apply(ctx, t: t)
            drawFrame(ctx, t: t)
        }
    }
}
