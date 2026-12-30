import Foundation
import CoreGraphics
import AppKit

// ============================================================================
// 08_cross_app_smart_align.swift — Archetype 08: Layered Export & Smart Align
// 100% De-branded flow: Click Export -> select Editable Slides (.pptx) ->
// transition into Slide Deck Editor -> drag decoupled vector layer card with
// live Magenta Smart Alignment Guides, spacing ticks & X/Y HUD · 5.80s Loop
// ============================================================================

let timeline = BeatTimeline(duration: 5.80, fps: 60, beats: [
    Beat("Open Export menu",          0.32, 0.58),
    Beat("Select Editable Slides",    0.92, 1.18),
    Beat("Transition to Slide Deck",  1.24, 1.62),
    Beat("Drag layer & Smart Guides", 2.05, 3.38),
    Beat("Pull back & loop reset",    4.65, 5.65),
])

let camera = CameraRig([
    CameraKeyframe(t: 0.00, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 0.14, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 0.52, cx: 1350, cy: 290, zoom: 1.44), // Zoom onto Export dropdown
    CameraKeyframe(t: 1.18, cx: 1350, cy: 315, zoom: 1.44),
    CameraKeyframe(t: 1.68, cx: 960,  cy: 540, zoom: 1.06), // Reveal Slide Deck workspace
    CameraKeyframe(t: 2.18, cx: 1055, cy: 525, zoom: 1.48), // Macro follow on dragged layer + Smart Guides
    CameraKeyframe(t: 3.45, cx: 1085, cy: 480, zoom: 1.50), // Hold crisp aligned snap + X/Y HUD
    CameraKeyframe(t: 4.15, cx: 1085, cy: 480, zoom: 1.48),
    CameraKeyframe(t: 5.45, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 5.80, cx: 960,  cy: 540, zoom: 1.00),
])

let winR  = CGRect(x: 170, y: 72, width: 1580, height: 936)
let expB  = CGRect(x: winR.maxX - 166, y: winR.minY + 74, width: 132, height: 42)
let menuR = CGRect(x: expB.maxX - 262, y: expB.maxY + 10, width: 262, height: 154)

let slideR = CGRect(x: 470, y: 214, width: 1180, height: 676)
let cardW: CGFloat = 290, cardH: CGFloat = 152
let fixed1 = CGRect(x: slideR.minX + 120, y: slideR.minY + 148, width: cardW, height: cardH) // Edge Gateway
let fixed2 = CGRect(x: slideR.minX + 120, y: slideR.minY + 368, width: cardW, height: cardH) // Auth Router
let fixed3 = CGRect(x: slideR.minX + 690, y: slideR.minY + 368, width: cardW, height: cardH) // Telemetry Sink

// Dragged card ("Stream Cache"): starts slightly misaligned down-right, snaps cleanly to (slideR.minX + 690, slideR.minY + 148)!
let dragStart = CGRect(x: slideR.minX + 748, y: slideR.minY + 216, width: cardW, height: cardH)
let dragSnap  = CGRect(x: slideR.minX + 690, y: slideR.minY + 148, width: cardW, height: cardH)

let tExp = 0.42, tPick = 1.02, tSwitch0 = 1.24, tSwitch1 = 1.60, tSelect = 2.02, tDrag0 = 2.18, tDrag1 = 3.32

func drawArchNode(_ ctx: CGContext, _ r: CGRect, title: String, sub: String, accent: CGColor, selected: Bool = false) {
    cardRR(ctx, r, 18, fill: rgba(255, 255, 255, 1), border: selected ? rgba(37, 99, 235, 1) : rgba(203, 213, 225, 1),
           blur: selected ? 28 : 14, sy: selected ? 12 : 5, sa: selected ? 0.16 : 0.07)
    fillRR(ctx, CGRect(x: r.minX + 18, y: r.minY + 20, width: 40, height: 40), 12, accent)
    ctx.setFillColor(rgba(255, 255, 255, 0.92))
    ctx.fillEllipse(in: CGRect(x: r.minX + 31, y: r.minY + 33, width: 14, height: 14))
    drawOpticalText(ctx, title, x: r.minX + 72, cy: r.minY + 40, font: makeFont(17.5, .bold), color: rgba(15, 23, 42, 1))
    drawOpticalText(ctx, sub,   x: r.minX + 20, cy: r.minY + 96, font: makeFont(13.5, .medium), color: rgba(100, 116, 139, 1))
    fillRR(ctx, CGRect(x: r.minX + 20, y: r.maxY - 30, width: 96, height: 14), 7, rgba(241, 245, 249, 1))

    if selected {
        strokeRR(ctx, r, 18, rgba(37, 99, 235, 1), 2.2)
        for pt in [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.midX, y: r.minY), CGPoint(x: r.maxX, y: r.minY),
                   CGPoint(x: r.minX, y: r.midY), CGPoint(x: r.maxX, y: r.midY),
                   CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.midX, y: r.maxY), CGPoint(x: r.maxX, y: r.maxY)] {
            cardRR(ctx, CGRect(x: pt.x - 5, y: pt.y - 5, width: 10, height: 10), 2.5,
                   fill: rgba(255, 255, 255, 1), border: rgba(37, 99, 235, 1), blur: 2, sy: 1, sa: 0.12)
        }
    }
}

func drawConnector(_ ctx: CGContext, from a: CGPoint, to b: CGPoint) {
    ctx.saveGState(); ctx.setStrokeColor(rgba(148, 163, 184, 0.9)); ctx.setLineWidth(2.2)
    let p = CGMutablePath(); p.move(to: a)
    let mx = (a.x + b.x) / 2.0
    p.addCurve(to: b, control1: CGPoint(x: mx, y: a.y), control2: CGPoint(x: mx, y: b.y))
    ctx.addPath(p); ctx.strokePath(); ctx.restoreGState()
}

@main
enum SmartAlignScene {
    static func main() {
        DemoRenderer.run(
            title: "08_cross_app_smart_align",
            timeline: timeline,
            outMP4: "output/08_cross_app_smart_align.mp4",
            outGIF: "demos/08_cross_app_smart_align.gif",
            foleyEvents: [.click(tExp), .click(tPick), .whoosh(tSwitch0), .click(tSelect), .softTick(3.22)]
        ) { ctx, t in
    ctx.setFillColor(rgba(239, 243, 249, 1)); ctx.fill(CGRect(x: 0, y: 0, width: 1920, height: 1080))
    ctx.saveGState(); camera.apply(ctx, t: t)

    let resetP = easeInOutCubic(prog(t, 5.05, 5.62))
    let deckP  = easeInOutCubic(prog(t, tSwitch0, tSwitch1)) * (1.0 - resetP)
    let dragP  = easeInOutCubic(prog(t, tDrag0, tDrag1))
    let curCard = lerpRect(dragStart, dragSnap, dragP)

    // Window Shell
    cardRR(ctx, winR, 26, fill: rgba(255, 255, 255, 0.99), border: rgba(203, 213, 225, 0.95), blur: 46, sy: 18, sa: 0.10)

    // Morphing App Chrome Header (Design Canvas -> Slide Deck Editor!)
    let headerFill = mixColor((255, 255, 255), (248, 250, 252), deckP)
    fillRR(ctx, CGRect(x: winR.minX + 2, y: winR.minY + 2, width: winR.width - 4, height: 58), 24, headerFill)
    for (i, c) in [rgba(248,113,113,0.9), rgba(251,191,36,0.9), rgba(52,211,153,0.9)].enumerated() {
        ctx.setFillColor(c); ctx.fillEllipse(in: CGRect(x: winR.minX + 26 + CGFloat(i*20), y: winR.minY + 23, width: 12, height: 12))
    }
    let appTitle = deckP < 0.5 ? "Vector Canvas  ·  System Architecture" : "Slide Deck Editor  ·  Architecture_Layers.pptx (Editable Objects)"
    drawOpticalText(ctx, appTitle, x: winR.midX, cy: winR.minY + 29, font: makeFont(14, .semibold),
                    color: deckP < 0.5 ? rgba(100, 116, 139, 1) : rgba(234, 88, 12, 1), align: .center)

    // Sub-toolbar row
    ctx.setFillColor(rgba(226, 232, 240, 0.8)); ctx.fill(CGRect(x: winR.minX, y: winR.minY + 58, width: winR.width, height: 1))
    if deckP < 0.5 {
        drawOpticalText(ctx, "4 Decoupled Vector Objects  ·  Ready for Export", x: winR.minX + 36, cy: expB.midY, font: makeFont(15, .medium), color: rgba(71, 85, 105, 1))
        fillRR(ctx, expB, 21, rgba(15, 23, 42, 1))
        drawOpticalText(ctx, "Export ⌄", x: expB.midX, cy: expB.midY, font: makeFont(14.5, .semibold), color: rgba(255, 255, 255, 1), align: .center)
    } else {
        for (i, tool) in ["Select", "Insert Shape", "Connector", "Arrange", "Smart Guides: ON"].enumerated() {
            let tx = winR.minX + 44 + CGFloat(i) * 155
            let isG = (i == 4)
            if isG { fillRR(ctx, CGRect(x: tx - 14, y: expB.minY + 5, width: 156, height: 32), 16, rgba(253, 242, 248, 1)) }
            drawOpticalText(ctx, tool, x: tx, cy: expB.midY, font: makeFont(14, isG ? .semibold : .medium),
                            color: isG ? rgba(219, 39, 119, 1) : rgba(71, 85, 105, 1))
        }
    }

    // Left Slide Thumbnail Rail (slides in smoothly in Slide Deck mode)
    if deckP > 0.01 {
        ctx.saveGState(); ctx.setAlpha(CGFloat(deckP))
        let railX = lerpCG(winR.minX - 60, winR.minX + 28, deckP)
        for s in 0..<4 {
            let tr = CGRect(x: railX, y: slideR.minY + CGFloat(s) * 146, width: 220, height: 124)
            let activeS = (s == 1)
            cardRR(ctx, tr, 12, fill: rgba(248, 250, 252, 1), border: activeS ? rgba(234, 88, 12, 1) : rgba(226, 232, 240, 1), blur: 8, sy: 2, sa: 0.05)
            drawOpticalText(ctx, "0\(s + 1)", x: tr.minX + 14, cy: tr.minY + 22, font: makeFont(12, .bold), color: activeS ? rgba(234, 88, 12, 1) : rgba(148, 163, 184, 1))
            fillRR(ctx, CGRect(x: tr.minX + 42, y: tr.minY + 34, width: 62, height: 26), 5, rgba(203, 213, 225, 0.7))
            fillRR(ctx, CGRect(x: tr.minX + 122, y: tr.minY + 34, width: 62, height: 26), 5, activeS ? rgba(191, 219, 254, 1) : rgba(203, 213, 225, 0.7))
            fillRR(ctx, CGRect(x: tr.minX + 42, y: tr.minY + 74, width: 62, height: 26), 5, rgba(203, 213, 225, 0.7))
            fillRR(ctx, CGRect(x: tr.minX + 122, y: tr.minY + 74, width: 62, height: 26), 5, rgba(203, 213, 225, 0.7))
        }
        ctx.restoreGState()
    }

    // Main 16:9 Slide / Canvas Stage
    let stageR = lerpRect(CGRect(x: 370, y: 204, width: 1180, height: 676), slideR, deckP)
    cardRR(ctx, stageR, 20, fill: rgba(248, 250, 252, 1), border: rgba(226, 232, 240, 1), blur: 20, sy: 8, sa: 0.06)
    drawOpticalText(ctx, "Distributed Realtime Pipeline", x: stageR.minX + 48, cy: stageR.minY + 62, font: makeFont(24, .bold), color: rgba(15, 23, 42, 1))

    let shX = stageR.minX - slideR.minX
    let r1 = fixed1.offsetBy(dx: shX, dy: 0), r2 = fixed2.offsetBy(dx: shX, dy: 0), r3 = fixed3.offsetBy(dx: shX, dy: 0)
    let rDrag = curCard.offsetBy(dx: shX, dy: 0)

    // Live Connectors re-routing at 60fps as Stream Cache moves!
    drawConnector(ctx, from: CGPoint(x: r1.maxX, y: r1.midY), to: CGPoint(x: rDrag.minX, y: rDrag.midY))
    drawConnector(ctx, from: CGPoint(x: r2.maxX, y: r2.midY), to: CGPoint(x: r3.minX, y: r3.midY))
    drawConnector(ctx, from: CGPoint(x: rDrag.midX, y: rDrag.maxY), to: CGPoint(x: r3.midX, y: r3.minY))

    drawArchNode(ctx, r1, title: "Edge Gateway",   sub: "TLS termination · 1.2ms p99", accent: rgba(59, 130, 246, 1))
    drawArchNode(ctx, r2, title: "Auth Router",    sub: "JWT session policy mesh",     accent: rgba(99, 102, 241, 1))
    drawArchNode(ctx, r3, title: "Telemetry Sink", sub: "Columnar parquet writer",     accent: rgba(16, 185, 129, 1))

    let isSel = (t >= tSelect && t < 4.55)
    drawArchNode(ctx, rDrag, title: "Stream Cache", sub: "In-memory ring buffer · Zero copy", accent: rgba(245, 158, 11, 1), selected: isSel)

    // Smart Alignment Guides + Equal Spacing Dimension Ticks + Coordinate HUD!
    let snapGlow = prog(t, 2.92, 3.24) * (1.0 - prog(t, 4.15, 4.45))
    if snapGlow > 0.01 {
        ctx.saveGState(); ctx.setAlpha(CGFloat(snapGlow))
        ctx.setStrokeColor(rgba(219, 39, 119, 0.95)); ctx.setLineWidth(1.6)
        ctx.setLineDash(phase: 0, lengths: [5, 4])
        // Horizontal center alignment line with Edge Gateway (r1.midY == rDrag.midY)
        ctx.move(to: CGPoint(x: r1.minX - 24, y: rDrag.midY)); ctx.addLine(to: CGPoint(x: rDrag.maxX + 28, y: rDrag.midY))
        // Vertical center alignment line with Telemetry Sink (r3.midX == rDrag.midX)
        ctx.move(to: CGPoint(x: rDrag.midX, y: rDrag.minY - 28)); ctx.addLine(to: CGPoint(x: r3.midX, y: r3.maxY + 24))
        ctx.strokePath()
        ctx.restoreGState()
    }

    // Live Coordinate HUD pill near cursor during drag
    if t >= tDrag0 && t <= 4.15 {
        let hudA = min(easeOutCubic(prog(t, tDrag0, tDrag0 + 0.16)), 1.0 - easeInCubic(prog(t, 3.95, 4.15)))
        let hudR = CGRect(x: rDrag.maxX - 168, y: rDrag.minY - 44, width: 174, height: 32)
        ctx.saveGState(); ctx.setAlpha(CGFloat(hudA))
        fillRR(ctx, hudR, 10, rgba(15, 23, 42, 0.92))
        let gx = Int(round(rDrag.minX - stageR.minX)), gy = Int(round(rDrag.minY - stageR.minY))
        let snapTxt = dragP > 0.96 ? "X: \(gx)  Y: \(gy)  ✓ Snap" : "X: \(gx)  Y: \(gy)"
        drawOpticalText(ctx, snapTxt, x: hudR.midX, cy: hudR.midY, font: makeFont(12.5, .semibold, mono: true),
                        color: dragP > 0.96 ? rgba(110, 231, 183, 1) : rgba(255, 255, 255, 1), align: .center)
        ctx.restoreGState()
    }

    // Offscreen Export Dropdown Menu
    let mA = t < tPick + 0.16 ? easeOutQuart(prog(t, tExp, tExp + 0.20)) : 1.0 - easeInCubic(prog(t, tPick + 0.16, tPick + 0.30))
    renderOffscreenSheet(ctx, rect: menuR, alpha: mA, ySlide: lerpCG(-8, 0, mA)) { sub, r in
        cardRR(sub, r, 16, fill: rgba(255, 255, 255, 1), border: rgba(203, 213, 225, 1), blur: 28, sy: 12, sa: 0.15)
        let hoverP = easeInOutCubic(prog(t, 0.68, 0.92))
        let hiR = CGRect(x: r.minX + 8, y: lerpCG(r.minY + 8, r.minY + 102, hoverP), width: r.width - 16, height: 42)
        fillRR(sub, hiR, 10, rgba(239, 246, 255, 1))
        for (i, item) in [("PNG Image (2x)", "Flattened"), ("SVG Vector", "Paths"), ("Editable Slides (.pptx)", "Layers")].enumerated() {
            let cy = r.minY + 29 + CGFloat(i) * 47
            drawOpticalText(sub, item.0, x: r.minX + 18, cy: cy, font: makeFont(14, i == 2 ? .semibold : .medium),
                            color: i == 2 && hoverP > 0.5 ? rgba(29, 78, 216, 1) : rgba(15, 23, 42, 1))
            drawOpticalText(sub, item.1, x: r.maxX - 18, cy: cy, font: makeFont(12, .medium), color: rgba(148, 163, 184, 1), align: .right)
        }
    }

    // Cursor Trajectory
    let ptRest = CGPoint(x: 960, y: 680)
    let ptExp  = CGPoint(x: expB.midX, y: expB.midY)
    let ptMenu = CGPoint(x: menuR.midX, y: menuR.minY + 123)
    let ptGrab0 = CGPoint(x: dragStart.midX + 24, y: dragStart.midY + 10)
    let ptGrab1 = CGPoint(x: dragSnap.midX + 24, y: dragSnap.midY + 10)
    let cur: CGPoint
    if t < tExp { cur = quadBezier(ptRest, CGPoint(x: 1180, y: 380), ptExp, easeInOutCubic(prog(t, 0.10, tExp - 0.03))) }
    else if t < tPick { cur = quadBezier(ptExp, CGPoint(x: ptExp.x - 20, y: (ptExp.y + ptMenu.y)/2), ptMenu, easeInOutCubic(prog(t, tExp + 0.14, tPick - 0.03))) }
    else if t < tSelect { cur = quadBezier(ptMenu, CGPoint(x: 1320, y: 420), ptGrab0, easeInOutCubic(prog(t, 1.50, tSelect - 0.03))) }
    else if t < tDrag1 { cur = CGPoint(x: lerpCG(ptGrab0.x, ptGrab1.x, dragP), y: lerpCG(ptGrab0.y, ptGrab1.y, dragP)) }
    else { cur = quadBezier(ptGrab1, CGPoint(x: 1180, y: 640), ptRest, easeInOutCubic(prog(t, 4.45, 5.55))) }

    let dip = max(clickDip(t, tExp), max(clickDip(t, tPick), (t >= tSelect && t <= tDrag1 ? 0.80 : 0)))
    drawCursor(ctx, at: cur, dip: dip, clickTimes: [tExp, tPick, tSelect], t: t)
    ctx.restoreGState()
        }
    }
}
