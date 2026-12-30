import Foundation
import CoreGraphics
import AppKit

// ============================================================================
// 02_layered_3d_lift.swift — Archetype 02: 34° Isometric Pseudo-3D Layer Lift
// Compiles with shared kernel:
//   swiftc -O core/DemoEngine.swift examples/02_layered_3d_lift.swift -o output/demo02
// Features: High-detail industrial design render tilted into 34° isometric space
// with 4 separated Z-depth glass layers, leader callouts & CameraRig tracking.
// ============================================================================

let timeline02 = BeatTimeline(duration: 5.20, fps: 60, beats: [
    Beat("Click Split Layers action",  0.35, 0.62),
    Beat("34 deg isometric Z-lift",    0.68, 1.75),
    Beat("Callout leader inspection",  1.65, 3.55),
    Beat("Re-flatten for clean loop",  3.95, 4.95),
])

let camera02 = CameraRig([
    CameraKeyframe(t: 0.00, cx: 960, cy: 540, zoom: 1.00),
    CameraKeyframe(t: 0.55, cx: 960, cy: 520, zoom: 1.12),
    CameraKeyframe(t: 1.85, cx: 960, cy: 499, zoom: 1.14),
    CameraKeyframe(t: 3.55, cx: 960, cy: 499, zoom: 1.14),
    CameraKeyframe(t: 4.95, cx: 960, cy: 540, zoom: 1.00),
])

@main
enum Layered3DLiftScene {
    static func main() {
        let isoArt = loadAssetImage("assets/style_iso.jpg", fallbackTop: (226, 232, 240), fallbackBot: (148, 163, 184))

        DemoRenderer.run(
            title: "02_layered_3d_lift",
            timeline: timeline02,
            outMP4: "output/02_layered_3d_lift.mp4",
            outGIF: "demos/02_layered_3d_lift.gif",
            foleyEvents: [.click(0.46), .whoosh(0.74, duration: 0.48), .whoosh(4.05, duration: 0.42)]
        ) { ctx, t in
            let bg = CGGradient(colorsSpace: demoColorSpace,
                                colors: [rgba(241, 245, 251, 1), rgba(248, 250, 253, 1), rgba(235, 241, 249, 1)] as CFArray,
                                locations: [0, 0.5, 1])!
            ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 1920, y: 1080), options: [])

            ctx.saveGState(); camera02.apply(ctx, t: t)

            let liftUp   = easeInOutCubic(prog(t, 0.65, 1.65))
            let liftDown = easeInOutCubic(prog(t, 3.95, 4.88))
            let lift = liftUp * (1.0 - liftDown)

            // Top Floating Inspector Pill
            let barR = CGRect(x: 650, y: 96, width: 620, height: 52)
            cardRR(ctx, barR, 26, fill: rgba(255, 255, 255, 0.96), border: rgba(203, 213, 225, 0.9), blur: 20, sy: 6, sa: 0.07)
            let splitBtn = CGRect(x: barR.minX + 8, y: barR.minY + 6, width: 172, height: 40)
            fillRR(ctx, splitBtn, 20, mixColor((241, 245, 249), (15, 23, 42), lift > 0.05 ? 1 : 0))
            drawOpticalText(ctx, "◇  Split Layers", x: splitBtn.midX, cy: splitBtn.midY, font: makeFont(14.5, .semibold),
                            color: mixColor((15, 23, 42), (255, 255, 255), lift > 0.05 ? 1 : 0), align: .center)
            drawOpticalText(ctx, "Isometric 34°   ·   Z-Depth: \(Int(round(lift * 100)))%   ·   Detail views",
                            x: splitBtn.maxX + 22, cy: barR.midY, font: makeFont(13.5, .medium, mono: true), color: rgba(71, 85, 105, 1))

            // Helper: apply 34-degree pseudo-3D isometric projection around center (960, 575) with vertical Z elevation!
            func drawIsoPlane(zOffset: CGFloat, shadowAlpha: CGFloat, body: (CGContext, CGRect) -> Void) {
                let baseR = CGRect(x: 470, y: 235, width: 980, height: 610)
                ctx.saveGState()
                ctx.translateBy(x: 960, y: 555 - zOffset * CGFloat(lift))
                let tiltScaleY = lerpCG(1.0, 0.74, lift)
                let shearX     = lerpCG(0.0, -0.26, lift)
                let rot        = lerpCG(0.0, 0.16, lift)
                ctx.scaleBy(x: 1.0, y: tiltScaleY)
                ctx.concatenate(CGAffineTransform(a: 1, b: 0, c: shearX, d: 1, tx: 0, ty: 0))
                ctx.rotate(by: rot)
                ctx.translateBy(x: -960, y: -555)
                if shadowAlpha > 0.005 {
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -26 * CGFloat(lift) - 8), blur: 36, color: rgba(15, 23, 42, shadowAlpha))
                    fillRR(ctx, baseR, 28, rgba(255, 255, 255, 0.02))
                    ctx.restoreGState()
                }
                body(ctx, baseR)
                ctx.restoreGState()
            }

            // Plane 0 (Z = 0): Studio Base Plate & Ambient Grid
            drawIsoPlane(zOffset: 0, shadowAlpha: 0.14) { c, r in
                cardRR(c, r, 28, fill: rgba(255, 255, 255, 0.96), border: rgba(203, 213, 225, 1), blur: 24, sy: 10, sa: 0.08)
                drawAspectFillImage(c, isoArt, in: r.insetBy(dx: 14, dy: 14), radius: 20, alpha: CGFloat(1.0 - 0.52 * lift))
            }

            // Plane 1 (Z = +62pt): Decoupled Primary Hardware Cutout Sheet (Frosted Glass Frame + Center Crop)
            if lift > 0.01 {
                drawIsoPlane(zOffset: 62, shadowAlpha: 0.18 * CGFloat(lift)) { c, r in
                    let midR = r.insetBy(dx: 130, dy: 72)
                    fillRR(c, midR, 24, rgba(255, 255, 255, 0.30 * CGFloat(lift)))
                    drawAspectFillImage(c, isoArt, in: midR, radius: 24, zoom: 1.24, alpha: CGFloat(lift))
                    strokeRR(c, midR, 24, rgba(59, 130, 246, CGFloat(0.85 * lift)), 2.2)
                }
            }

            // Plane 2 (Z = +124pt): Upper Acoustic Ring Highlight Layer
            if lift > 0.02 {
                drawIsoPlane(zOffset: 124, shadowAlpha: 0.14 * CGFloat(lift)) { c, r in
                    let topR = CGRect(x: r.midX - 210, y: r.minY + 95, width: 420, height: 245)
                    drawAspectFillImage(c, isoArt, in: topR, radius: 22, zoom: 1.65, panY: 36, alpha: CGFloat(0.95 * lift))
                    strokeRR(c, topR, 22, rgba(99, 102, 241, CGFloat(0.9 * lift)), 2.4)
                }
            }

            // Plane 3 (Screen-space crisp callout leader badges synced to lifted planes!)
            if lift > 0.15 {
                let ca = CGFloat(prog(Double(lift), 0.15, 0.85))
                ctx.saveGState(); ctx.setAlpha(ca)
                let callouts: [(CGPoint, CGPoint, String, RGBTuple)] = [
                    (CGPoint(x: 960, y: 318), CGPoint(x: 1305, y: 248), "03   Detail", (99, 102, 241)),
                    (CGPoint(x: 845, y: 468), CGPoint(x: 470,  y: 412), "02   Controls",  (37, 99, 235)),
                    (CGPoint(x: 1030, y: 645), CGPoint(x: 1320, y: 690), "01   Base",   (15, 23, 42)),
                ]
                for (anchor, boxPt, label, col) in callouts {
                    ctx.setStrokeColor(rgba(col.0, col.1, col.2, 0.75)); ctx.setLineWidth(1.8)
                    ctx.move(to: anchor); ctx.addLine(to: boxPt); ctx.strokePath()
                    ctx.setFillColor(rgba(col.0, col.1, col.2, 1))
                    ctx.fillEllipse(in: CGRect(x: anchor.x - 4.5, y: anchor.y - 4.5, width: 9, height: 9))

                    let bw = measureTextWidth(label, makeFont(16, .semibold)) + 30
                    let bx = boxPt.x < 960 ? boxPt.x - bw : boxPt.x
                    let pill = CGRect(x: bx, y: boxPt.y - 18, width: bw, height: 36)
                    cardRR(ctx, pill, 18, fill: rgba(255, 255, 255, 0.98), border: rgba(col.0, col.1, col.2, 0.45), blur: 14, sy: 5, sa: 0.10)
                    drawOpticalText(ctx, label, x: pill.midX, cy: pill.midY, font: makeFont(16, .semibold),
                                    color: rgba(col.0, col.1, col.2, 1), align: .center)
                }
                ctx.restoreGState()
            }

            let ptBtn = CGPoint(x: splitBtn.midX, y: splitBtn.midY)
            let cur = t < 0.48
                ? quadBezier(CGPoint(x: 960, y: 640), CGPoint(x: 820, y: 340), ptBtn, easeInOutCubic(prog(t, 0.08, 0.44)))
                : quadBezier(ptBtn, CGPoint(x: 1180, y: 380), CGPoint(x: 1210, y: 540), easeInOutCubic(prog(t, 0.65, 1.35)))
            drawCursor(ctx, at: cur, dip: clickDip(t, 0.46), clickTimes: [0.46], t: t, alpha: CGFloat(prog(t, 0, 0.10) * (1.0 - prog(t, 1.60, 2.00))))
            ctx.restoreGState()
        }
    }
}
