import Foundation
import CoreGraphics
import AppKit

// ============================================================================
// 01_kinetic_brand_launch.swift — Archetype 01: Flagship Dark Studio Launch
// Compiles with shared kernel:
//   swiftc -O core/DemoEngine.swift examples/01_kinetic_brand_launch.swift -o output/demo01
// Features: Dark obsidian glass stage, spring-assembled kinetic typography,
// macro CameraRig zoom into glowing AI prompt composer + live studio render card.
// ============================================================================

let timeline01 = BeatTimeline(duration: 5.40, fps: 60, beats: [
    Beat("Spring wordmark entrance",  0.12, 0.95),
    Beat("Macro zoom to composer",    1.15, 1.85),
    Beat("Fast prompt & render card", 1.75, 3.60),
    Beat("Return wide for loop",      4.45, 5.25),
])

let camera01 = CameraRig([
    CameraKeyframe(t: 0.00, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 1.05, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 1.80, cx: 960,  cy: 546, zoom: 1.18),
    CameraKeyframe(t: 3.85, cx: 960,  cy: 556, zoom: 1.16),
    CameraKeyframe(t: 5.20, cx: 960,  cy: 540, zoom: 1.00),
])

@main
enum KineticBrandScene {
    static func main() {
        let heroArt = loadAssetImage("assets/style_glass.jpg", fallbackTop: (56, 189, 248), fallbackBot: (99, 102, 241))
        let subArt  = loadAssetImage("assets/style_iso.jpg",   fallbackTop: (245, 158, 11), fallbackBot: (15, 23, 42))

        DemoRenderer.run(
            title: "01_kinetic_brand_launch",
            timeline: timeline01,
            outMP4: "output/01_kinetic_brand_launch.mp4",
            outGIF: "demos/01_kinetic_brand_launch.gif",
            foleyEvents: [.whoosh(0.18), .whoosh(1.25), .click(2.68)]
        ) { ctx, t in
            let resetP = easeInOutCubic(prog(t, 4.75, 5.30))

            // Deep studio obsidian canvas + radial indigo-cyan aura
            let bg = CGGradient(colorsSpace: demoColorSpace,
                                colors: [rgba(8, 11, 20, 1), rgba(14, 19, 34, 1), rgba(9, 12, 22, 1)] as CFArray,
                                locations: [0, 0.52, 1])!
            ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 1920, y: 1080), options: [])

            ctx.saveGState(); camera01.apply(ctx, t: t)

            let aura = CGGradient(colorsSpace: demoColorSpace,
                                  colors: [rgba(99, 102, 241, 0.24), rgba(56, 189, 248, 0.08), rgba(0, 0, 0, 0)] as CFArray,
                                  locations: [0, 0.48, 1])!
            ctx.drawRadialGradient(aura, startCenter: CGPoint(x: 960, y: 470), startRadius: 20,
                                   endCenter: CGPoint(x: 960, y: 470), endRadius: 680, options: [])

            // Subtle precision studio grid lines
            ctx.setStrokeColor(rgba(255, 255, 255, 0.045)); ctx.setLineWidth(1)
            for gx in stride(from: CGFloat(240), through: 1680, by: 120) {
                ctx.move(to: CGPoint(x: gx, y: 80)); ctx.addLine(to: CGPoint(x: gx, y: 1000))
            }
            ctx.strokePath()

            // 1. Kinetic Spring Wordmark & Co-Brand Track
            let introP = easeOutBack(prog(t, 0.10, 0.78)) * (1.0 - resetP)
            let liftY  = lerpCG(0, -68, easeInOutCubic(prog(t, 1.15, 1.80)) * (1.0 - resetP))

            let pillR = CGRect(x: 785, y: 206 + liftY + lerpCG(22, 0, introP), width: 350, height: 38)
            fillRR(ctx, pillR, 19, rgba(255, 255, 255, 0.07))
            strokeRR(ctx, pillR, 19, rgba(129, 140, 248, 0.45), 1.2)
            drawOpticalText(ctx, "✦  KINETIC STUDIO  ·  60FPS ENGINE", x: 960, cy: pillR.midY,
                            font: makeFont(13, .bold, mono: true), color: rgba(199, 210, 254, 1), align: .center)

            let tokens = ["Design", "in", "Motion."]
            let f = makeFont(92, .heavy)
            var tx = 960 - (tokens.map { measureTextWidth($0, f) }.reduce(0, +) + 56) / 2
            for (i, tok) in tokens.enumerated() {
                let tp = (1 - resetP) * easeOutBack(prog(t, 0.16 + Double(i) * 0.11, 0.74 + Double(i) * 0.11))
                let col = (i == 2) ? rgba(125, 211, 252, CGFloat(clamp01(tp))) : rgba(248, 250, 252, CGFloat(clamp01(tp)))
                drawOpticalText(ctx, tok, x: tx, cy: 326 + liftY + lerpCG(36, 0, tp), font: f, color: col)
                tx += measureTextWidth(tok, f) + 28
            }

            // 2. Glassmorphic AI Composer Bar
            let compY = 468 + liftY * 0.45
            let compR = CGRect(x: 430, y: compY, width: 1060, height: 124)
            cardRR(ctx, compR, 26, fill: rgba(20, 27, 45, 0.94), border: rgba(148, 163, 184, 0.28), blur: 36, sy: 16, sa: 0.45)

            // Reference miniature chip inside composer
            let refChip = CGRect(x: compR.minX + 22, y: compR.minY + 22, width: 108, height: 80)
            drawAspectFillImage(ctx, subArt, in: refChip, radius: 14)
            strokeRR(ctx, refChip, 14, rgba(255, 255, 255, 0.24), 1.2)

            let prompt = "Turn the headphones into iridescent glass."
            let chars = resetP > 0.5 ? 0 : Int(floor(Double(prompt.count) * prog(t, 1.55, 2.45)))
            let shown = chars > 0 ? String(prompt.prefix(chars)) : "Describe the material and lighting…"
            drawOpticalText(ctx, shown, x: refChip.maxX + 24, cy: compR.minY + 48,
                            font: makeFont(23, .medium),
                            color: chars > 0 ? rgba(248, 250, 252, 1) : rgba(148, 163, 184, 0.75))
            drawOpticalText(ctx, "Studio  /  Glass  /  16:9", x: refChip.maxX + 24, cy: compR.minY + 86,
                            font: makeFont(13.5, .medium, mono: true), color: rgba(125, 211, 252, 0.85))

            let genBtn = CGRect(x: compR.maxX - 164, y: compR.midY - 25, width: 140, height: 50)
            let dip = clickDip(t, 2.68)
            let btnActive = chars > 10 ? 1.0 : 0.0
            fillRR(ctx, genBtn.insetBy(dx: CGFloat(dip * 3), dy: CGFloat(dip * 2)), 25,
                   mixColor((30, 41, 59), (99, 102, 241), btnActive))
            drawOpticalText(ctx, (t >= 2.74 && resetP < 0.5) ? "Rendered ✦" : "Generate ↑",
                            x: genBtn.midX, cy: genBtn.midY, font: makeFont(15.5, .bold), color: rgba(255, 255, 255, 1), align: .center)

            // 3. Revealed High-Detail Studio Artwork Showcase Card below Composer!
            let revP = easeOutQuart(prog(t, 2.76, 3.38)) * (1.0 - resetP)
            if revP > 0.01 {
                let artCard = CGRect(x: 520, y: compR.maxY + 26 + lerpCG(28, 0, revP), width: 880, height: 340)
                ctx.saveGState(); ctx.setAlpha(CGFloat(revP))
                cardRR(ctx, artCard, 24, fill: rgba(15, 23, 42, 1), border: rgba(125, 211, 252, 0.45), blur: 40, sy: 18, sa: 0.5)
                let kbZoom = 1.02 + 0.05 * prog(t, 2.76, 4.80)
                drawAspectFillImage(ctx, heroArt, in: artCard.insetBy(dx: 8, dy: 8), radius: 18, zoom: CGFloat(kbZoom), alpha: CGFloat(revP))

                let badge = CGRect(x: artCard.minX + 24, y: artCard.minY + 24, width: 214, height: 34)
                fillRR(ctx, badge, 17, rgba(15, 23, 42, 0.78))
                strokeRR(ctx, badge, 17, rgba(255, 255, 255, 0.22), 1)
                drawOpticalText(ctx, "●  OUTPUT · 1920×1080 60FPS", x: badge.midX, cy: badge.midY,
                                font: makeFont(11.5, .bold, mono: true), color: rgba(110, 231, 183, 1), align: .center)
                ctx.restoreGState()
            }

            let cur = t < 2.68
                ? quadBezier(CGPoint(x: 1120, y: 760), CGPoint(x: 1260, y: 620), CGPoint(x: genBtn.midX, y: genBtn.midY), easeInOutCubic(prog(t, 1.95, 2.64)))
                : quadBezier(CGPoint(x: genBtn.midX, y: genBtn.midY), CGPoint(x: 1340, y: 700), CGPoint(x: 1120, y: 760), easeInOutCubic(prog(t, 4.30, 5.15)))
            let curAlpha = CGFloat(min(prog(t, 1.85, 2.10), 1.0 - resetP))
            drawCursor(ctx, at: cur, dip: dip, clickTimes: [2.68], t: t, alpha: curAlpha)
            ctx.restoreGState()
        }
    }
}
