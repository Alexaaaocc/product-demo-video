import Foundation
import CoreGraphics
import AppKit

// ============================================================================
// 07_canvas_brush_edit.swift — Archetype 07: Canvas Brush Mask & In-Place Edit
// 100% De-branded creative canvas: click Region Edit -> paint translucent violet
// brush stroke -> offscreen glass prompt popover -> shimmer wipe reveals warm
// sculptural amber glass lamp casting ambient desk glow · Camera Follow · 5.60s
// ============================================================================

let timeline = BeatTimeline(duration: 5.60, fps: 60, beats: [
    Beat("Click Region Edit tool",   0.38, 0.62),
    Beat("Paint brush mask stroke",  0.76, 1.48),
    Beat("Popover open & fast type", 1.56, 2.46),
    Beat("Click Apply & wipe reveal",2.64, 3.55),
    Beat("Pull back for clean loop", 4.55, 5.45),
])

let camera = CameraRig([
    CameraKeyframe(t: 0.00, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 0.14, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 0.56, cx: 700,  cy: 300, zoom: 1.40), // Zoom to Region Edit pill
    CameraKeyframe(t: 1.45, cx: 1195, cy: 500, zoom: 1.48), // Track brush stroke across desk right side
    CameraKeyframe(t: 2.50, cx: 1090, cy: 590, zoom: 1.52), // Frame masked region + in-place prompt popover
    CameraKeyframe(t: 3.65, cx: 1195, cy: 505, zoom: 1.44), // Admire warm amber glass lamp reveal
    CameraKeyframe(t: 4.30, cx: 1195, cy: 505, zoom: 1.42),
    CameraKeyframe(t: 5.40, cx: 960,  cy: 540, zoom: 1.00), // Seamless pull-back
    CameraKeyframe(t: 5.60, cx: 960,  cy: 540, zoom: 1.00),
])

let winR = CGRect(x: 180, y: 74, width: 1560, height: 932)
let tbR  = CGRect(x: 470, y: 152, width: 980, height: 54)
let regBtn = CGRect(x: tbR.minX + 10, y: tbR.minY + 7, width: 156, height: 40)
let artR = CGRect(x: 390, y: 236, width: 1140, height: 670)
let maskCenter = CGPoint(x: artR.minX + 905, y: artR.minY + 282)
let popR = CGRect(x: artR.minX + 630, y: artR.minY + 462, width: 470, height: 156)
let applyBtn = CGRect(x: popR.maxX - 118, y: popR.maxY - 50, width: 102, height: 36)

let tTool = 0.48, tBrush0 = 0.78, tBrush1 = 1.46, tPop = 1.56, tType0 = 1.68, tType1 = 2.42, tApply = 2.66

func curPos07(_ t: Double) -> CGPoint {
    let ptStart = CGPoint(x: 960, y: 690)
    let ptTool  = CGPoint(x: regBtn.midX, y: regBtn.midY)
    let b0      = CGPoint(x: maskCenter.x - 42, y: maskCenter.y - 117)
    let b1      = CGPoint(x: maskCenter.x + 36, y: maskCenter.y + 123)
    let ptApp   = CGPoint(x: applyBtn.midX, y: applyBtn.midY)
    if t < tTool { return quadBezier(ptStart, CGPoint(x: 720, y: 440), ptTool, easeInOutCubic(prog(t, 0.12, tTool - 0.03))) }
    if t < tBrush0 { return quadBezier(ptTool, CGPoint(x: 880, y: 260), b0, easeInOutCubic(prog(t, tTool + 0.08, tBrush0 - 0.02))) }
    if t < tBrush1 {
        let p = easeInOutCubic(prog(t, tBrush0, tBrush1))
        return CGPoint(x: lerpCG(b0.x, b1.x, p) + CGFloat(sin(p * .pi * 2.0)) * 62, y: lerpCG(b0.y, b1.y, p))
    }
    if t < tApply { return quadBezier(b1, CGPoint(x: popR.maxX - 40, y: maskCenter.y + 130), ptApp, easeInOutCubic(prog(t, 2.22, tApply - 0.03))) }
    return quadBezier(ptApp, CGPoint(x: 1120, y: 760), ptStart, easeInOutCubic(prog(t, 4.45, 5.42)))
}

@main
enum CanvasBrushScene {
    static func main() {
        let before = loadAssetImage("assets/desk_before.jpg")
        let after = loadAssetImage("assets/desk_after.jpg")
        DemoRenderer.run(
            title: "07_canvas_brush_edit",
            timeline: timeline,
            outMP4: "output/07_canvas_brush_edit.mp4",
            outGIF: "demos/07_canvas_brush_edit.gif",
            foleyEvents: [.click(tTool), .whoosh(tBrush0, duration: 0.55), .click(tApply)]
        ) { ctx, t in
    let bg = CGGradient(colorsSpace: demoColorSpace, colors: [rgba(238, 243, 251, 1), rgba(247, 249, 253, 1)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 1920, y: 1080), options: [])

    ctx.saveGState(); camera.apply(ctx, t: t)
    let resetP = easeInOutCubic(prog(t, 4.90, 5.45))

    // App shell
    cardRR(ctx, winR, 26, fill: rgba(255, 255, 255, 0.98), border: rgba(203, 213, 225, 0.9), blur: 44, sy: 18, sa: 0.10)
    for (i, c) in [rgba(248,113,113,0.9), rgba(251,191,36,0.9), rgba(52,211,153,0.9)].enumerated() {
        ctx.setFillColor(c); ctx.fillEllipse(in: CGRect(x: winR.minX + 26 + CGFloat(i*20), y: winR.minY + 22, width: 12, height: 12))
    }
    drawOpticalText(ctx, "Canvas Studio  ·  In-Place Region Redraw", x: winR.midX, cy: winR.minY + 28, font: makeFont(14, .medium), color: rgba(100, 116, 139, 1), align: .center)

    // Floating Top Toolbar
    cardRR(ctx, tbR, 27, fill: rgba(255, 255, 255, 1), border: rgba(226, 232, 240, 1), blur: 20, sy: 6, sa: 0.07)
    let toolOn = (t >= tTool && t < 3.40) ? 1.0 : 0.0
    fillRR(ctx, regBtn, 20, mixColor((248, 250, 252), (238, 242, 255), toolOn))
    if toolOn > 0.5 { strokeRR(ctx, regBtn, 20, rgba(99, 102, 241, 0.8), 1.4) }
    drawOpticalText(ctx, "✦ Region Edit", x: regBtn.midX, cy: regBtn.midY, font: makeFont(14.5, .semibold),
                    color: mixColor((30, 41, 59), (79, 70, 229), toolOn), align: .center)
    for (i, lbl) in ["Vectorize", "Text Layer", "Upscale 4x", "Remove BG"].enumerated() {
        drawOpticalText(ctx, lbl, x: regBtn.maxX + 68 + CGFloat(i) * 145, cy: tbR.midY, font: makeFont(14.5, .medium), color: rgba(71, 85, 105, 1), align: .center)
    }
    let expBtn = CGRect(x: tbR.maxX - 124, y: tbR.minY + 7, width: 114, height: 40)
    fillRR(ctx, expBtn, 20, rgba(15, 23, 42, 1))
    drawOpticalText(ctx, "Export ⌄", x: expBtn.midX, cy: expBtn.midY, font: makeFont(14, .semibold), color: rgba(255, 255, 255, 1), align: .center)

    // Artwork Canvas + Smooth Reveal Wipe
    let revP = easeInOutCubic(prog(t, tApply + 0.14, 3.45)) * (1.0 - resetP)
    drawAspectFillImage(ctx, before, in: artR, radius: 12)
    if revP > 0 {
        ctx.saveGState()
        ctx.clip(to: CGRect(x: artR.minX, y: artR.minY, width: artR.width, height: artR.height * revP))
        drawAspectFillImage(ctx, after, in: artR, radius: 12)
        ctx.restoreGState()
    }

    // Corner resize handles on selected artwork
    for pt in [CGPoint(x: artR.minX, y: artR.minY), CGPoint(x: artR.maxX, y: artR.minY),
               CGPoint(x: artR.minX, y: artR.maxY), CGPoint(x: artR.maxX, y: artR.maxY)] {
        cardRR(ctx, CGRect(x: pt.x - 6, y: pt.y - 6, width: 12, height: 12), 3, fill: rgba(255, 255, 255, 1), border: rgba(59, 130, 246, 1), blur: 2, sy: 1, sa: 0.1)
    }

    // Translucent Violet Brush Mask Stroke
    let brushP = easeInOutCubic(prog(t, tBrush0, tBrush1))
    let brushFade = 1.0 - easeOutCubic(prog(t, tApply + 0.10, tApply + 0.48))
    if brushP > 0.01 && brushFade > 0.01 {
        ctx.saveGState()
        ctx.setAlpha(CGFloat(0.46 * brushFade))
        ctx.setStrokeColor(rgba(124, 58, 237, 1))
        ctx.setLineWidth(156); ctx.setLineCap(.round); ctx.setLineJoin(.round)
        let steps = max(2, Int(Double(28) * brushP))
        let path = CGMutablePath()
        for s in 0...steps {
            let u = Double(s) / 28.0
            let px = lerpCG(maskCenter.x - 42, maskCenter.x + 36, u) + CGFloat(sin(u * .pi * 2.0)) * 62
            let py = lerpCG(maskCenter.y - 117, maskCenter.y + 123, u)
            if s == 0 { path.move(to: CGPoint(x: px, y: py)) } else { path.addLine(to: CGPoint(x: px, y: py)) }
        }
        ctx.addPath(path); ctx.strokePath()
        ctx.restoreGState()
    }

    // Shimmer scanline ring during generation reveal
    if (t >= tApply + 0.08 && t <= 3.45) || (resetP > 0 && resetP < 1) {
        let sp = resetP > 0 ? resetP : prog(t, tApply + 0.08, 3.45)
        let sy = artR.minY + artR.height * revP
        ctx.saveGState()
        ctx.setStrokeColor(rgba(251, 191, 36, CGFloat(sin(sp * .pi) * 0.9)))
        ctx.setLineWidth(3.0)
        ctx.move(to: CGPoint(x: artR.minX, y: sy)); ctx.addLine(to: CGPoint(x: artR.maxX, y: sy))
        ctx.strokePath(); ctx.restoreGState()
    }

    // Unified Offscreen In-Place Region Prompt Popover
    let popA = t < tApply + 0.12 ? easeOutQuart(prog(t, tPop, tPop + 0.22)) : 1.0 - easeInCubic(prog(t, tApply + 0.12, tApply + 0.32))
    renderOffscreenSheet(ctx, rect: popR, alpha: popA, ySlide: lerpCG(10, 0, popA)) { sub, r in
        cardRR(sub, r, 20, fill: rgba(255, 255, 255, 0.98), border: rgba(199, 210, 254, 1), blur: 32, sy: 14, sa: 0.16)
        drawOpticalText(sub, "REGION PROMPT", x: r.minX + 20, cy: r.minY + 26, font: makeFont(11.5, .bold), color: rgba(99, 102, 241, 1))
        let prompt = "Replace the plant with an amber desk lamp."
        let n = Int(floor(Double(prompt.count) * prog(t, tType0, tType1)))
        let shown = n > 0 ? String(prompt.prefix(n)) : "Describe what to change inside the brushed mask..."
        drawOpticalText(sub, shown, x: r.minX + 20, cy: r.minY + 64, font: makeFont(15.5, .medium),
                        color: n > 0 ? rgba(15, 23, 42, 1) : rgba(148, 163, 184, 1))

        let ab = CGRect(x: r.maxX - 118, y: r.maxY - 50, width: 102, height: 36)
        fillRR(sub, ab, 18, n > 4 ? rgba(79, 70, 229, 1) : rgba(226, 232, 240, 1))
        drawOpticalText(sub, "Apply ✦", x: ab.midX, cy: ab.midY, font: makeFont(14, .semibold),
                        color: n > 4 ? rgba(255, 255, 255, 1) : rgba(100, 116, 139, 1), align: .center)
    }

    let dip = max(clickDip(t, tTool), max(clickDip(t, tApply), (t >= tBrush0 && t <= tBrush1 ? 0.75 : 0)))
    drawCursor(ctx, at: curPos07(t), dip: dip, clickTimes: [tTool, tApply], t: t)
    ctx.restoreGState()
        }
    }
}
