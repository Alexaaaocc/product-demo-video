import Foundation
import CoreGraphics

// ============================================================================
// 00_minimal_starter.swift — < 75-Line Standalone Starter (Compile & Verify)
// Build & run:
//   swiftc -O core/DemoEngine.swift examples/00_minimal_starter.swift -o output/starter
//   ./output/starter && ./output/starter --verify output/00_minimal_starter.mp4
// ============================================================================

let timeline = BeatTimeline(duration: 3.20, fps: 60, beats: [
    Beat("Zoom onto toggle card", 0.20, 0.85),
    Beat("Click & open popover",  1.00, 1.45),
    Beat("Return to wide loop",   2.30, 3.05),
])

let camera = CameraRig([
    CameraKeyframe(t: 0.00, cx: 960, cy: 540, zoom: 1.00),
    CameraKeyframe(t: 0.85, cx: 960, cy: 510, zoom: 1.38),
    CameraKeyframe(t: 2.15, cx: 960, cy: 510, zoom: 1.38),
    CameraKeyframe(t: 3.05, cx: 960, cy: 540, zoom: 1.00),
])

let tClick = 1.00
let btnRect = CGRect(x: 840, y: 430, width: 240, height: 56)
let popRect = CGRect(x: 780, y: 502, width: 360, height: 112)

@main
enum StarterScene {
    static func main() {
        DemoRenderer.run(
            title: "00_minimal_starter",
            timeline: timeline,
            outMP4: "output/00_minimal_starter.mp4",
            foleyEvents: [.click(tClick), .whoosh(0.25)]
        ) { ctx, t in
            ctx.setFillColor(rgba(244, 247, 252, 1)); ctx.fill(CGRect(x: 0, y: 0, width: 1920, height: 1080))
            ctx.saveGState(); camera.apply(ctx, t: t)

            cardRR(ctx, CGRect(x: 560, y: 310, width: 800, height: 420), 26, fill: rgba(255, 255, 255, 1), border: rgba(226, 232, 240, 1))
            drawOpticalText(ctx, "Deterministic 60fps UI Starter", x: 960, cy: 376, font: makeFont(24, .bold), color: rgba(15, 23, 42, 1), align: .center)

            let active = (t >= tClick && t < 2.55) ? 1.0 : 0.0
            fillRR(ctx, btnRect, 28, mixColor((241, 245, 249), (15, 23, 42), active))
            drawOpticalText(ctx, active > 0.5 ? "Live Preview ✓" : "Inspect Motion ⌄", x: btnRect.midX, cy: btnRect.midY,
                            font: makeFont(16, .semibold), color: mixColor((30, 41, 59), (255, 255, 255), active), align: .center)

            let popAlpha = t < 2.35 ? easeOutQuart(prog(t, tClick, tClick + 0.22)) : 1.0 - easeInCubic(prog(t, 2.35, 2.55))
            renderOffscreenSheet(ctx, rect: popRect, alpha: popAlpha, ySlide: lerpCG(-8, 0, popAlpha)) { sub, r in
                cardRR(sub, r, 16, fill: rgba(255, 255, 255, 1), border: rgba(203, 213, 225, 1), blur: 24, sy: 10, sa: 0.14)
                drawOpticalText(sub, "Cap-height centered · Offscreen composited", x: r.midX, cy: r.midY,
                                font: makeFont(15, .medium), color: rgba(51, 65, 85, 1), align: .center)
            }

            let cur = t < tClick ? quadBezier(CGPoint(x: 1180, y: 660), CGPoint(x: 1080, y: 510), CGPoint(x: 960, y: 458), easeInOutCubic(prog(t, 0.15, tClick - 0.03)))
                                 : quadBezier(CGPoint(x: 960, y: 458), CGPoint(x: 1080, y: 580), CGPoint(x: 1180, y: 660), easeInOutCubic(prog(t, 2.35, 3.05)))
            drawCursor(ctx, at: cur, dip: clickDip(t, tClick), clickTimes: [tClick], t: t)
            ctx.restoreGState()
        }
    }
}
