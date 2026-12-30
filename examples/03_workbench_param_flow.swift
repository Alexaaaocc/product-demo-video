import Foundation
import CoreGraphics
import AppKit

// ============================================================================
// 03_workbench_param_flow.swift — Archetype 03: Camera-Tracked Workbench UI
// Compiles with shared kernel:
//   swiftc -O core/DemoEngine.swift examples/03_workbench_param_flow.swift -o output/demo03
// Features: macOS desktop app shell, crisp vector tab icons, gliding pill,
// fast 2-line typing, offscreen Settings popover (16:9 + live Duration slider),
// rich Recent Renders thumbnails, and Screen-Studio-grade CameraRig follow.
// ============================================================================

let timeline03 = BeatTimeline(duration: 5.60, fps: 60, beats: [
    Beat("Switch to Motion [Beta] tab", 0.44, 0.78),
    Beat("Fast 2-line prompt typing",   0.85, 1.62),
    Beat("Open popover & pick 16:9",    1.96, 2.70),
    Beat("Drag Duration slider 4->10s", 2.86, 3.46),
    Beat("Click Generate & pull back",  4.14, 5.45),
])

let camera03 = CameraRig([
    CameraKeyframe(t: 0.00, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 0.14, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 0.52, cx: 640,  cy: 335, zoom: 1.44),
    CameraKeyframe(t: 0.80, cx: 660,  cy: 345, zoom: 1.44),
    CameraKeyframe(t: 1.52, cx: 860,  cy: 410, zoom: 1.36),
    CameraKeyframe(t: 2.14, cx: 1345, cy: 648, zoom: 1.55),
    CameraKeyframe(t: 2.86, cx: 1345, cy: 656, zoom: 1.56),
    CameraKeyframe(t: 3.44, cx: 1405, cy: 660, zoom: 1.62),
    CameraKeyframe(t: 3.72, cx: 1405, cy: 645, zoom: 1.58),
    CameraKeyframe(t: 4.16, cx: 1390, cy: 525, zoom: 1.50),
    CameraKeyframe(t: 4.58, cx: 1390, cy: 525, zoom: 1.48),
    CameraKeyframe(t: 5.42, cx: 960,  cy: 540, zoom: 1.00),
])

private func drawCamIcon(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ col: CGColor) {
    ctx.saveGState(); ctx.setStrokeColor(col); ctx.setLineWidth(1.6); ctx.setLineCap(.round); ctx.setLineJoin(.round)
    ctx.addPath(rrect(CGRect(x: cx - 8.5, y: cy - 5.2, width: 11.5, height: 10.4), 2.2)); ctx.strokePath()
    let tri = CGMutablePath()
    tri.move(to: CGPoint(x: cx + 3.5, y: cy - 1.8)); tri.addLine(to: CGPoint(x: cx + 8.5, y: cy - 4.8))
    tri.addLine(to: CGPoint(x: cx + 8.5, y: cy + 4.8)); tri.addLine(to: CGPoint(x: cx + 3.5, y: cy + 1.8)); tri.closeSubpath()
    ctx.addPath(tri); ctx.strokePath(); ctx.restoreGState()
}

private func drawSlidersIcon(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ col: CGColor) {
    ctx.saveGState(); ctx.setStrokeColor(col); ctx.setLineWidth(1.6); ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: cx - 7, y: cy - 4)); ctx.addLine(to: CGPoint(x: cx + 7, y: cy - 4))
    ctx.move(to: CGPoint(x: cx - 7, y: cy + 4)); ctx.addLine(to: CGPoint(x: cx + 7, y: cy + 4)); ctx.strokePath()
    ctx.setFillColor(col)
    ctx.fillEllipse(in: CGRect(x: cx - 4, y: cy - 6.5, width: 5, height: 5))
    ctx.fillEllipse(in: CGRect(x: cx + 1, y: cy + 1.5, width: 5, height: 5))
    ctx.restoreGState()
}

@main
enum WorkbenchParamFlowScene {
    static func main() {
        let thumbRef = loadAssetImage("assets/style_iso.jpg",     fallbackTop: (56, 189, 248), fallbackBot: (99, 102, 241))
        let rec1     = loadAssetImage("assets/style_glass.jpg",   fallbackTop: (30, 41, 59),   fallbackBot: (15, 23, 42))
        let rec2     = loadAssetImage("assets/coastal_sunset.jpg",fallbackTop: (251, 146, 60), fallbackBot: (239, 68, 68))
        let rec3     = loadAssetImage("assets/style_clay.jpg",    fallbackTop: (52, 211, 153), fallbackBot: (13, 148, 136))
        let rec4     = loadAssetImage("assets/style_arch.jpg",    fallbackTop: (167, 139, 250),fallbackBot: (99, 102, 241))

        let winR  = CGRect(x: 160, y: 74, width: 1600, height: 932)
        let wbX: CGFloat = 310, wbW: CGFloat = 1300
        let tabR  = CGRect(x: wbX, y: 218, width: wbW, height: 60)
        let tabY  = tabR.midY
        let cardR = CGRect(x: wbX, y: tabR.maxY, width: wbW, height: 292)
        let btmY  = cardR.maxY - 46

        let pill0 = CGRect(x: wbX + 10, y: tabY - 21, width: 154, height: 42)
        let pill1 = CGRect(x: wbX + 172, y: tabY - 21, width: 176, height: 42)
        let subR  = CGRect(x: cardR.maxX - 26 - 118, y: btmY - 24, width: 118, height: 48)
        let setR  = CGRect(x: subR.minX - 18 - 220, y: btmY - 20, width: 220, height: 40)
        let popR  = CGRect(x: setR.minX - 40, y: cardR.maxY + 12, width: 416, height: 266)

        let arStrip = CGRect(x: popR.minX + 20, y: popR.minY + 46, width: popR.width - 40, height: 62)
        let arCellW = (arStrip.width - 10) / 5.0
        let sMinX = popR.minX + 24, sMaxX = popR.minX + 286, sY = popR.minY + 188
        func sXFor(_ sec: Double) -> CGFloat { lerpCG(sMinX, sMaxX, clamp01((sec - 4.0) / 12.0)) }

        let tTab = 0.50, tType0 = 0.85, tType1 = 1.60
        let tSetOpen = 1.98, tPick169 = 2.52, tDrag0 = 2.86, tDrag1 = 3.44, tSetClose0 = 3.68, tSetClose1 = 3.86, tSub = 4.18

        DemoRenderer.run(
            title: "03_workbench_param_flow",
            timeline: timeline03,
            outMP4: "output/03_workbench_param_flow.mp4",
            outGIF: "demos/03_workbench_param_flow.gif",
            foleyEvents: [.click(tTab), .click(tSetOpen), .click(tPick169), .softTick(3.15), .click(tSub)]
        ) { ctx, t in
            let bg = CGGradient(colorsSpace: demoColorSpace,
                                colors: [rgba(238, 244, 255, 1), rgba(246, 248, 252, 1), rgba(236, 241, 249, 1)] as CFArray,
                                locations: [0, 0.5, 1])!
            ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 1920, y: 1080), options: [])

            ctx.saveGState(); camera03.apply(ctx, t: t)
            let resetP = easeInOutCubic(prog(t, 4.90, 5.45))

            cardRR(ctx, winR, 26, fill: rgba(255, 255, 255, 0.98), border: rgba(203, 213, 225, 0.85), blur: 48, sy: 20, sa: 0.10)
            ctx.setFillColor(rgba(241, 245, 249, 0.9)); ctx.fill(CGRect(x: winR.minX, y: winR.minY + 56, width: winR.width, height: 1))
            for (i, c) in [rgba(248,113,113,0.9), rgba(251,191,36,0.9), rgba(52,211,153,0.9)].enumerated() {
                ctx.setFillColor(c); ctx.fillEllipse(in: CGRect(x: winR.minX + 26 + CGFloat(i*20), y: winR.minY + 23, width: 12, height: 12))
            }
            drawOpticalText(ctx, "Workspace  ·  Motion Studio", x: winR.midX, cy: winR.minY + 29, font: makeFont(14, .medium), color: rgba(100, 116, 139, 1), align: .center)
            drawOpticalText(ctx, "Create something in motion.", x: wbX, cy: 174, font: makeFont(30, .bold), color: rgba(15, 23, 42, 1))

            // Tab Bar
            ctx.saveGState(); ctx.addPath(rrect(CGRect(x: tabR.minX, y: tabR.minY, width: tabR.width, height: tabR.height + 24), 22)); ctx.clip()
            let tg = CGGradient(colorsSpace: demoColorSpace, colors: [rgba(224, 238, 255, 0.95), rgba(236, 245, 255, 0.52), rgba(248, 250, 252, 0)] as CFArray, locations: [0, 0.5, 0.92])!
            ctx.drawLinearGradient(tg, start: CGPoint(x: tabR.minX, y: tabY), end: CGPoint(x: tabR.maxX, y: tabY), options: [])
            ctx.restoreGState()

            let swP = easeInOutCubic(prog(t, tTab, tTab + 0.26)) * (1.0 - resetP)
            cardRR(ctx, lerpRect(pill0, pill1, swP), 16, fill: rgba(255, 255, 255, 1), border: rgba(226, 232, 240, 0.95), blur: 12, sy: 3, sa: 0.07)

            let c0 = mixColor((15, 23, 42), (71, 85, 105), swP)
            let c1 = mixColor((71, 85, 105), (15, 23, 42), swP)
            drawOpticalText(ctx, "▣  Visual", x: pill0.minX + 24, cy: tabY, font: makeFont(16.5, swP < 0.5 ? .semibold : .medium), color: c0)
            drawCamIcon(ctx, pill1.minX + 26, tabY, c1)
            drawOpticalText(ctx, "Motion", x: pill1.minX + 46, cy: tabY, font: makeFont(16.5, swP >= 0.5 ? .semibold : .medium), color: c1)
            let betaR = CGRect(x: pill1.maxX - 54, y: tabY - 10, width: 42, height: 20)
            fillRR(ctx, betaR, 10, rgba(255, 255, 255, 0.96)); strokeRR(ctx, betaR, 10, rgba(148, 163, 184, 0.6))
            drawOpticalText(ctx, "Beta", x: betaR.midX, cy: betaR.midY, font: makeFont(11, .medium), color: c1, align: .center)
            drawOpticalText(ctx, "❖  Diagram", x: pill1.maxX + 32, cy: tabY, font: makeFont(16.5, .medium), color: rgba(71, 85, 105, 1))
            drawOpticalText(ctx, "▤  Data", x: pill1.maxX + 162, cy: tabY, font: makeFont(16.5, .medium), color: rgba(71, 85, 105, 1))

            // Input Card
            let focusP = (t >= tType0 && t < tSetOpen) ? 1.0 : 0.0
            cardRR(ctx, cardR, 22, fill: rgba(255, 255, 255, 1), border: mixColor((226, 232, 240), (147, 197, 253), focusP), blur: 28, sy: 10, sa: 0.065)

            let thR = CGRect(x: cardR.minX + 26, y: cardR.minY + 22, width: 86, height: 54)
            drawAspectFillImage(ctx, thumbRef, in: thR, radius: 10)
            strokeRR(ctx, thR, 10, rgba(203, 213, 225, 0.9))
            let plusR = CGRect(x: thR.maxX + 12, y: thR.minY, width: 54, height: 54)
            strokeRR(ctx, plusR, 12, rgba(203, 213, 225, 1), 1.4)
            drawOpticalText(ctx, "+", x: plusR.midX, cy: plusR.midY, font: makeFont(22, .light), color: rgba(100, 116, 139, 1), align: .center)

            let pLine1 = "Animate modular glass acoustics assembling smoothly in 3D space,"
            let pLine2 = "with warm studio rim lighting and crisp C² easing transitions."
            let pFull  = pLine1 + " " + pLine2
            let typed  = resetP > 0.5 ? 0 : Int(floor(Double(pFull.count) * prog(t, tType0, tType1)))
            let pFont  = makeFont(19.5, .regular)
            if typed == 0 {
                drawOpticalText(ctx, "Describe the motion, camera pacing, and final composition...", x: cardR.minX + 28, cy: cardR.minY + 116, font: pFont, color: rgba(148, 163, 184, 1))
            } else {
                drawOpticalText(ctx, String(pLine1.prefix(min(typed, pLine1.count))), x: cardR.minX + 28, cy: cardR.minY + 116, font: pFont, color: rgba(15, 23, 42, 1))
                if typed > pLine1.count + 1 {
                    drawOpticalText(ctx, String(pLine2.prefix(min(typed - pLine1.count - 1, pLine2.count))), x: cardR.minX + 28, cy: cardR.minY + 146, font: pFont, color: rgba(15, 23, 42, 1))
                }
            }

            let curSec = resetP > 0.5 ? 4.0 : lerp(4.0, 10.0, easeInOutCubic(prog(t, tDrag0, tDrag1)))
            let is169 = t >= tPick169 && resetP < 0.5
            let credits = Int(round(lerp(120, 260, (curSec - 4.0) / 6.0)))

            if t >= tSetOpen && t <= tSetClose1 { fillRR(ctx, setR, 10, rgba(241, 245, 249, 1)) }
            drawSlidersIcon(ctx, setR.minX + 20, btmY, rgba(30, 41, 59, 1))
            drawOpticalText(ctx, "\(is169 ? "16:9" : "Auto") · 1080p · \(Int(round(curSec)))s ⌄", x: setR.minX + 38, cy: btmY, font: makeFont(15.5, .medium), color: rgba(30, 41, 59, 1))

            let sW = lerpCG(48, 118, swP)
            let sR = CGRect(x: cardR.maxX - 26 - sW, y: btmY - 24, width: sW, height: 48)
            let actP = typed > 0 ? 1.0 : 0.0
            fillRR(ctx, sR.insetBy(dx: CGFloat(clickDip(t, tSub) * 3), dy: CGFloat(clickDip(t, tSub) * 2)), 24, mixColor((235, 240, 246), (15, 23, 42), actP))
            let fg = mixColor((71, 85, 105), (255, 255, 255), actP)
            if swP > 0.3 {
                drawOpticalText(ctx, (t >= tSub + 0.06 && resetP < 0.5) ? "Queued ✓" : "✦ \(credits) ↑", x: sR.midX, cy: btmY, font: makeFont(15, .semibold), color: fg, align: .center)
            } else {
                drawOpticalText(ctx, "↑", x: sR.midX, cy: btmY, font: makeFont(18, .semibold), color: fg, align: .center)
            }

            // Recent Renders Strip with Rich Artwork Thumbnails!
            drawOpticalText(ctx, "RECENT STUDIO RENDERS", x: wbX, cy: cardR.maxY + 46, font: makeFont(12, .semibold), color: rgba(148, 163, 184, 1))
            for (i, item) in [(rec1, "Iridescent Acoustics · 60fps"), (rec2, "Cliffside Pavilion · 16:9"),
                              (rec3, "Clay Diorama · 1080p"), (rec4, "Sunlit Atrium · Watercolor")].enumerated() {
                let rr = CGRect(x: wbX + CGFloat(i) * 332, y: cardR.maxY + 68, width: 304, height: 186)
                cardRR(ctx, rr, 16, fill: rgba(255, 255, 255, 1), border: rgba(226, 232, 240, 0.9), blur: 14, sy: 5, sa: 0.05)
                drawAspectFillImage(ctx, item.0, in: CGRect(x: rr.minX + 10, y: rr.minY + 10, width: rr.width - 20, height: 130), radius: 10)
                drawOpticalText(ctx, item.1, x: rr.minX + 14, cy: rr.maxY - 22, font: makeFont(13.5, .medium), color: rgba(51, 65, 85, 1))
            }

            // Unified Offscreen Settings Popover
            let popA = (t >= tSetOpen && t <= tSetClose1)
                ? (t < tSetClose0 ? easeOutQuart(prog(t, tSetOpen, tSetOpen + 0.22)) : 1.0 - easeInCubic(prog(t, tSetClose0, tSetClose1)))
                : 0.0
            renderOffscreenSheet(ctx, rect: popR, alpha: popA, ySlide: lerpCG(-10, 0, popA)) { sub, r in
                cardRR(sub, r, 18, fill: rgba(255, 255, 255, 1), border: rgba(226, 232, 240, 0.95), blur: 32, sy: 14, sa: 0.14)
                drawOpticalText(sub, "Aspect ratio", x: r.minX + 20, cy: r.minY + 26, font: makeFont(15, .semibold), color: rgba(15, 23, 42, 1))
                let strip = CGRect(x: r.minX + 20, y: r.minY + 46, width: r.width - 40, height: 62)
                fillRR(sub, strip, 14, rgba(248, 250, 252, 1))
                let selP = easeInOutCubic(prog(t, tPick169, tPick169 + 0.18))
                cardRR(sub, CGRect(x: lerpCG(strip.minX + 5, strip.minX + 5 + arCellW, selP), y: strip.minY + 5, width: arCellW, height: strip.height - 10),
                       10, fill: rgba(255, 255, 255, 1), border: rgba(226, 232, 240, 0.95), blur: 6, sy: 2, sa: 0.06)
                for (i, lbl) in ["Auto", "16:9", "1:1", "4:3", "9:16"].enumerated() {
                    let isA = (i == 0 && !is169) || (i == 1 && is169)
                    drawOpticalText(sub, lbl, x: strip.minX + 5 + (CGFloat(i) + 0.5) * arCellW, cy: strip.midY,
                                    font: makeFont(13.5, isA ? .semibold : .regular),
                                    color: isA ? rgba(15, 23, 42, 1) : rgba(100, 116, 139, 1), align: .center)
                }

                drawOpticalText(sub, "Duration", x: r.minX + 20, cy: r.minY + 144, font: makeFont(15, .semibold), color: rgba(15, 23, 42, 1))
                let sy = r.minY + 188, tx0 = r.minX + 24, tx1 = r.minX + 286
                let tx = lerpCG(tx0, tx1, clamp01((curSec - 4.0) / 12.0))
                fillRR(sub, CGRect(x: tx0, y: sy - 3, width: tx1 - tx0, height: 6), 3, rgba(226, 232, 240, 1))
                fillRR(sub, CGRect(x: tx0, y: sy - 3, width: max(8, tx - tx0), height: 6), 3, rgba(15, 23, 42, 1))
                fillRR(sub, CGRect(x: tx - 9, y: sy - 9, width: 18, height: 18), 9, rgba(15, 23, 42, 1))
                let durB = CGRect(x: r.maxX - 20 - 82, y: sy - 19, width: 82, height: 38)
                fillRR(sub, durB, 10, rgba(15, 23, 42, 1))
                drawOpticalText(sub, "\(Int(round(curSec))) s", x: durB.midX, cy: durB.midY, font: makeFont(15, .semibold), color: rgba(255, 255, 255, 1), align: .center)
            }

            let ptRest = CGPoint(x: 960, y: 740), ptTab = CGPoint(x: pill1.midX, y: pill1.midY), ptSet = CGPoint(x: setR.midX, y: setR.midY)
            let pt169  = CGPoint(x: arStrip.minX + 5 + arCellW * 1.5, y: arStrip.midY)
            let ptSl4  = CGPoint(x: sXFor(4.0), y: sY), ptSl10 = CGPoint(x: sXFor(10.0), y: sY), ptSub = CGPoint(x: subR.midX, y: subR.midY)
            let cur: CGPoint
            if t < 0.10 { cur = ptRest }
            else if t < tTab { cur = quadBezier(ptRest, CGPoint(x: 680, y: 460), ptTab, easeInOutCubic(prog(t, 0.10, tTab - 0.03))) }
            else if t < tSetOpen { cur = quadBezier(ptTab, CGPoint(x: 920, y: 420), ptSet, easeInOutCubic(prog(t, 1.48, tSetOpen - 0.03))) }
            else if t < tPick169 { cur = quadBezier(ptSet, CGPoint(x: ptSet.x - 30, y: (ptSet.y + pt169.y)/2), pt169, easeInOutCubic(prog(t, tSetOpen + 0.16, tPick169 - 0.03))) }
            else if t < tDrag0 { cur = quadBezier(pt169, CGPoint(x: pt169.x - 16, y: (pt169.y + ptSl4.y)/2), ptSl4, easeInOutCubic(prog(t, tPick169 + 0.10, tDrag0 - 0.03))) }
            else if t < tDrag1 { cur = CGPoint(x: lerpCG(ptSl4.x, ptSl10.x, easeInOutCubic(prog(t, tDrag0, tDrag1))), y: sY) }
            else if t < tSub { cur = quadBezier(ptSl10, CGPoint(x: ptSub.x - 30, y: ptSl10.y - 60), ptSub, easeInOutCubic(prog(t, tDrag1 + 0.16, tSub - 0.03))) }
            else { cur = quadBezier(ptSub, CGPoint(x: 1200, y: 740), ptRest, easeInOutCubic(prog(t, 4.70, 5.50))) }

            let cDip = max(max(clickDip(t, tTab), clickDip(t, tSetOpen)), max(clickDip(t, tPick169), max(clickDip(t, tSub), (t >= tDrag0 && t <= tDrag1 ? 0.8 : 0))))
            drawCursor(ctx, at: cur, dip: cDip, clickTimes: [tTab, tSetOpen, tPick169, tSub], t: t)
            ctx.restoreGState()
        }
    }
}
