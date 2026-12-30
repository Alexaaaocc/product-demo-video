import AppKit
import CoreGraphics

// Keep each thumbnail and its expanded view in a single coordinate space.
@main
enum MaterialGallery {
    static func main() {
        let names = ["Glass", "Clay", "Watercolor", "Isometric", "Coast", "Industrial"]
        let art = ["style_glass", "style_clay", "style_arch", "style_iso", "coastal_sunset", "style_macro"]
            .map { loadAssetImage("assets/\($0).jpg") }
        let tiles = names.indices.map { i in
            CGRect(x: 96 + (i % 3) * 588, y: 170 + (i / 3) * 424, width: 552, height: 330)
        }
        let timeline = BeatTimeline(duration: 6, fps: 60, beats: [
            Beat("Open clay diorama", 0.48, 1.15),
            Beat("Return to grid", 2.14, 2.79),
            Beat("Open coastal painting", 3.28, 3.95),
            Beat("Return to grid", 5.07, 5.75)
        ])
        DemoRenderer.run(title: "06_shared_element_gallery", timeline: timeline,
                         outMP4: "output/06_shared_element_gallery.mp4",
                         outGIF: "demos/06_shared_element_gallery.gif",
                         foleyEvents: [.click(0.48), .whoosh(0.56), .click(3.28), .whoosh(3.36)]) { ctx, t in
            let ink = rgba(242, 243, 245)
            let muted = rgba(165, 169, 181)
            ctx.setFillColor(rgba(20, 21, 25))
            ctx.fill(CGRect(x: 0, y: 0, width: 1920, height: 1080))
            drawOpticalText(ctx, "Material studies", x: 96, cy: 94, font: makeFont(58, .semibold), color: ink)
            drawOpticalText(ctx, "COLLECTION    /    06", x: 1824, cy: 98,
                            font: makeFont(23, .medium, mono: true), color: muted, align: .right)

            let first = t < 2.85
            let active = first ? 1 : 4
            let open = first ? 0.48 : 3.28
            let close = first ? 2.14 : 5.07
            let p = easeInOutCubic(prog(t, open, open + 0.67)) - easeInOutCubic(prog(t, close, close + 0.65))
            let dest = CGRect(x: 160, y: 90, width: 1600, height: 900)
            for (i, rect) in tiles.enumerated() {
                if i != active { drawAspectFillImage(ctx, art[i], in: rect, radius: 20) }
                drawOpticalText(ctx, "0\(i+1)", x: rect.minX, cy: rect.maxY + 36,
                                font: makeFont(20, .medium, mono: true), color: muted)
                drawOpticalText(ctx, names[i], x: rect.minX + 55, cy: rect.maxY + 36,
                                font: makeFont(26, .medium), color: ink)
            }
            ctx.setFillColor(rgba(8, 9, 12, 0.92 * p))
            ctx.fill(CGRect(x: 0, y: 0, width: 1920, height: 1080))
            let frame = lerpRect(tiles[active], dest, p)
            drawAspectFillImage(ctx, art[active], in: frame, radius: 20, zoom: 1 + 0.06 * p * prog(t,open,close))
            let start = CGPoint(x: 1190, y: 537)
            let target = CGPoint(x: frame.midX, y: tiles[active].midY)
            let position = quadBezier(start, CGPoint(x: 1030, y: 495), target, easeInOutCubic(prog(t, open - 0.40, open)))
            let opacity = prog(t, open - 0.46, open - 0.26) * (1 - prog(t, open + 0.05, open + 0.30))
            drawCursor(ctx, at: position, dip: clickDip(t, open), clickTimes: [open], t: t, alpha: opacity)
        }
    }
}
