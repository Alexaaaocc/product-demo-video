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
    CameraKeyframe(t: 1.45, cx: 1115, cy: 500, zoom: 1.48), // Track brush stroke across desk right side
    CameraKeyframe(t: 2.50, cx: 1090, cy: 590, zoom: 1.52), // Frame masked region + in-place prompt popover
    CameraKeyframe(t: 3.65, cx: 1120, cy: 505, zoom: 1.44), // Admire warm amber glass lamp reveal
    CameraKeyframe(t: 4.30, cx: 1120, cy: 505, zoom: 1.42),
    CameraKeyframe(t: 5.40, cx: 960,  cy: 540, zoom: 1.00), // Seamless pull-back
    CameraKeyframe(t: 5.60, cx: 960,  cy: 540, zoom: 1.00),
])

let winR = CGRect(x: 180, y: 74, width: 1560, height: 932)
let tbR  = CGRect(x: 470, y: 152, width: 980, height: 54)
let regBtn = CGRect(x: tbR.minX + 10, y: tbR.minY + 7, width: 156, height: 40)
let artR = CGRect(x: 390, y: 236, width: 1140, height: 670)
let maskCenter = CGPoint(x: artR.minX + 795, y: artR.minY + 345)
let popR = CGRect(x: artR.minX + 540, y: artR.minY + 462, width: 470, height: 156)
let applyBtn = CGRect(x: popR.maxX - 118, y: popR.maxY - 50, width: 102, height: 36)

let tTool = 0.48, tBrush0 = 0.78, tBrush1 = 1.46, tPop = 1.56, tType0 = 1.68, tType1 = 2.42, tApply = 2.66

func drawStudioScene(_ ctx: CGContext, rect: CGRect, afterReveal: Double) {
    ctx.saveGState(); ctx.addPath(rrect(rect, 18)); ctx.clip()
    // Studio wall gradient (warms up subtly as amber lamp reveals!)
    let cTop = mixColor((228, 235, 245), (242, 234, 226), afterReveal)
    let cBot = mixColor((209, 219, 233), (229, 216, 204), afterReveal)
    let wg = CGGradient(colorsSpace: demoColorSpace, colors: [cTop, cBot] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(wg, start: CGPoint(x: rect.midX, y: rect.minY), end: CGPoint(x: rect.midX, y: rect.maxY), options: [])

    // Ambient warm radial glow when lamp is revealed
    if afterReveal > 0.01 {
        let lc = CGPoint(x: rect.minX + 795, y: rect.minY + 320)
        let hg = CGGradient(colorsSpace: demoColorSpace, colors: [
            rgba(251, 191, 36, CGFloat(0.50 * afterReveal)),
            rgba(245, 158, 11, CGFloat(0.16 * afterReveal)),
            rgba(245, 158, 11, 0.0)
        ] as CFArray, locations: [0, 0.45, 1])!
        ctx.drawRadialGradient(hg, startCenter: lc, startRadius: 12, endCenter: lc, endRadius: 340, options: [])
    }

    // Minimalist walnut/oak desk surface
    let deskY = rect.minY + 492
    fillRR(ctx, CGRect(x: rect.minX - 20, y: deskY, width: rect.width + 40, height: 220), 0,
           mixColor((196, 205, 218), (214, 198, 182), afterReveal))
    ctx.setFillColor(rgba(15, 23, 42, 0.08))
    ctx.fill(CGRect(x: rect.minX, y: deskY, width: rect.width, height: 3))

    // Left: Sleek Studio Display Monitor
    let monR = CGRect(x: rect.minX + 170, y: rect.minY + 138, width: 450, height: 282)
    fillRR(ctx, CGRect(x: monR.midX - 26, y: monR.maxY, width: 52, height: 72), 4, rgba(148, 163, 184, 1))
    fillRR(ctx, CGRect(x: monR.midX - 72, y: deskY - 10, width: 144, height: 10), 5, rgba(100, 116, 139, 1))
    cardRR(ctx, monR, 18, fill: rgba(15, 23, 42, 1), border: rgba(71, 85, 105, 1), blur: 22, sy: 10, sa: 0.16)
    let scrR = monR.insetBy(dx: 14, dy: 14)
    ctx.saveGState(); ctx.addPath(rrect(scrR, 10)); ctx.clip()
    let sg = CGGradient(colorsSpace: demoColorSpace, colors: [rgba(30, 41, 59, 1), rgba(15, 23, 42, 1)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(sg, start: scrR.origin, end: CGPoint(x: scrR.maxX, y: scrR.maxY), options: [])
    // Clean waveform UI bars inside display
    for i in 0..<7 {
        let bh = CGFloat([68, 112, 148, 96, 164, 124, 82][i])
        let bx = scrR.minX + 62 + CGFloat(i) * 46
        fillRR(ctx, CGRect(x: bx, y: scrR.maxY - 42 - bh, width: 26, height: bh), 6,
               mixColor((56, 189, 248), (251, 191, 36), afterReveal * 0.55, alpha: 0.88))
    }
    ctx.restoreGState()

    // Right Object Slot: Before = Slate Ceramic Planter | After = Sculptural Amber Glass Dome Lamp!
    let ox = rect.minX + 795
    if afterReveal < 0.999 {
        ctx.saveGState(); ctx.setAlpha(CGFloat(1.0 - afterReveal))
        // Before: Cool slate ceramic cylinder & geometric leaves
        fillRR(ctx, CGRect(x: ox - 54, y: deskY - 110, width: 108, height: 110), 18, rgba(100, 116, 139, 1))
        ctx.setFillColor(rgba(45, 138, 118, 1))
        ctx.fillEllipse(in: CGRect(x: ox - 62, y: deskY - 210, width: 58, height: 115))
        ctx.fillEllipse(in: CGRect(x: ox + 4, y: deskY - 226, width: 56, height: 128))
        ctx.setFillColor(rgba(20, 108, 92, 1))
        ctx.fillEllipse(in: CGRect(x: ox - 26, y: deskY - 246, width: 52, height: 146))
        ctx.restoreGState()
    }
    if afterReveal > 0.001 {
        ctx.saveGState(); ctx.setAlpha(CGFloat(afterReveal))
        // After: Bauhaus Sculptural Amber Glass Dome Lamp
        fillRR(ctx, CGRect(x: ox - 42, y: deskY - 14, width: 84, height: 14), 7, rgba(180, 83, 9, 1))
        fillRR(ctx, CGRect(x: ox - 16, y: deskY - 118, width: 32, height: 106), 14, rgba(217, 119, 6, 0.88))
        // Warm glowing filament core
        ctx.setFillColor(rgba(254, 243, 199, 0.96))
        ctx.fillEllipse(in: CGRect(x: ox - 28, y: deskY - 188, width: 56, height: 56))
        // Translucent blown-glass dome shade
        let dome = CGMutablePath()
        dome.addArc(center: CGPoint(x: ox, y: deskY - 134), radius: 88, startAngle: .pi, endAngle: 0, clockwise: false)
        dome.closeSubpath()
        ctx.addPath(dome); ctx.setFillColor(rgba(245, 158, 11, 0.78)); ctx.fillPath()
        ctx.addPath(dome); ctx.setStrokeColor(rgba(254, 243, 199, 0.9)); ctx.setLineWidth(2.5); ctx.strokePath()
        ctx.restoreGState()
    }
    ctx.restoreGState()
    strokeRR(ctx, rect, 18, rgba(59, 130, 246, 0.85), 2.0)
}

func curPos07(_ t: Double) -> CGPoint {
    let ptStart = CGPoint(x: 960, y: 690)
    let ptTool  = CGPoint(x: regBtn.midX, y: regBtn.midY)
    let b0      = CGPoint(x: maskCenter.x - 42, y: maskCenter.y - 80)
    let b1      = CGPoint(x: maskCenter.x + 36, y: maskCenter.y + 72)
    let ptApp   = CGPoint(x: applyBtn.midX, y: applyBtn.midY)
    if t < tTool { return quadBezier(ptStart, CGPoint(x: 720, y: 440), ptTool, easeInOutCubic(prog(t, 0.12, tTool - 0.03))) }
    if t < tBrush0 { return quadBezier(ptTool, CGPoint(x: 880, y: 260), b0, easeInOutCubic(prog(t, tTool + 0.08, tBrush0 - 0.02))) }
    if t < tBrush1 {
        let p = easeInOutCubic(prog(t, tBrush0, tBrush1))
        return CGPoint(x: lerpCG(b0.x, b1.x, p) + CGFloat(sin(p * .pi * 2.0)) * 28, y: lerpCG(b0.y, b1.y, p))
    }
    if t < tApply { return quadBezier(b1, CGPoint(x: popR.maxX - 40, y: maskCenter.y + 130), ptApp, easeInOutCubic(prog(t, 2.22, tApply - 0.03))) }
    return quadBezier(ptApp, CGPoint(x: 1120, y: 760), ptStart, easeInOutCubic(prog(t, 4.45, 5.42)))
}

@main
enum CanvasBrushScene {
    static func main() {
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
    drawStudioScene(ctx, rect: artR, afterReveal: revP)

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
        ctx.setLineWidth(116); ctx.setLineCap(.round); ctx.setLineJoin(.round)
        let steps = max(2, Int(Double(28) * brushP))
        let path = CGMutablePath()
        for s in 0...steps {
            let u = Double(s) / 28.0
            let px = lerpCG(maskCenter.x - 42, maskCenter.x + 36, u) + CGFloat(sin(u * .pi * 2.0)) * 28
            let py = lerpCG(maskCenter.y - 80, maskCenter.y + 72, u)
            if s == 0 { path.move(to: CGPoint(x: px, y: py)) } else { path.addLine(to: CGPoint(x: px, y: py)) }
        }
        ctx.addPath(path); ctx.strokePath()
        ctx.restoreGState()
    }

    // Shimmer scanline ring during generation reveal
    if t >= tApply + 0.08 && t <= 3.45 {
        let sp = prog(t, tApply + 0.08, 3.45)
        let sy = lerpCG(maskCenter.y - 135, maskCenter.y + 135, sp)
        ctx.saveGState()
        ctx.setStrokeColor(rgba(251, 191, 36, CGFloat(sin(sp * .pi) * 0.9)))
        ctx.setLineWidth(3.0)
        ctx.move(to: CGPoint(x: maskCenter.x - 110, y: sy)); ctx.addLine(to: CGPoint(x: maskCenter.x + 110, y: sy))
        ctx.strokePath(); ctx.restoreGState()
    }

    // Unified Offscreen In-Place Region Prompt Popover
    let popA = t < tApply + 0.12 ? easeOutQuart(prog(t, tPop, tPop + 0.22)) : 1.0 - easeInCubic(prog(t, tApply + 0.12, tApply + 0.32))
    renderOffscreenSheet(ctx, rect: popR, alpha: popA, ySlide: lerpCG(10, 0, popA)) { sub, r in
        cardRR(sub, r, 20, fill: rgba(255, 255, 255, 0.98), border: rgba(199, 210, 254, 1), blur: 32, sy: 14, sa: 0.16)
        drawOpticalText(sub, "REGION PROMPT", x: r.minX + 20, cy: r.minY + 26, font: makeFont(11.5, .bold), color: rgba(99, 102, 241, 1))
        let prompt = "Replace planter with sculptural amber glass dome lamp"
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
