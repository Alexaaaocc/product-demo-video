import Foundation
import CoreGraphics
import AppKit

// ============================================================================
// 04_smart_inspector_tune.swift — Archetype 04: Real-Pixel Optical Loupe & HEX
// Compiles with shared kernel:
//   swiftc -O core/DemoEngine.swift examples/04_smart_inspector_tune.swift -o output/demo04
// Features: High-res architectural coastal sunset artwork, REAL pixel RGBA
// bitmap sampling directly under 5 optical magnifying loupes, 2.2x magnified
// glass lens interior, live swatch HEX updates, and CameraRig tracking!
// ============================================================================

let timeline04 = BeatTimeline(duration: 5.20, fps: 60, beats: [
    Beat("Pop 5 optical sampling loupes", 0.16, 1.15),
    Beat("Zoom onto Loupe #3 & Swatch",   1.48, 2.15),
    Beat("Live pixel sample across sun",  2.15, 3.30),
    Beat("Return wide for seamless loop", 3.80, 4.95),
])

let camera04 = CameraRig([
    CameraKeyframe(t: 0.00, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 1.48, cx: 960,  cy: 540, zoom: 1.00),
    CameraKeyframe(t: 2.15, cx: 965,  cy: 634, zoom: 1.40),
    CameraKeyframe(t: 3.20, cx: 1055, cy: 636, zoom: 1.44),
    CameraKeyframe(t: 3.68, cx: 1055, cy: 636, zoom: 1.44),
    CameraKeyframe(t: 4.90, cx: 960,  cy: 540, zoom: 1.00),
])

// Real bitmap pixel sampler (7x7 box kernel in normalized [0,1]x[0,1] UV coordinates!)
private final class BitmapSampler {
    let img: CGImage
    let w: Int, h: Int
    let pixels: [UInt8]
    init(_ img: CGImage) {
        self.img = img; self.w = img.width; self.h = img.height
        var buf = [UInt8](repeating: 0, count: w * h * 4)
        let width = img.width, height = img.height
        buf.withUnsafeMutableBytes { bytes in
            let c = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                          space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.draw(img, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        self.pixels = buf
    }
    func sample(u: CGFloat, v: CGFloat) -> RGBTuple {
        let cx = min(w - 1, max(0, Int(round(u * CGFloat(w - 1)))))
        let cy = min(h - 1, max(0, Int(round(v * CGFloat(h - 1)))))
        var rSum = 0, gSum = 0, bSum = 0, cnt = 0
        for dy in -3...3 {
            for dx in -3...3 {
                let px = min(w - 1, max(0, cx + dx)), py = min(h - 1, max(0, cy + dy))
                let idx = (py * w + px) * 4
                rSum += Int(pixels[idx]); gSum += Int(pixels[idx + 1]); bSum += Int(pixels[idx + 2])
                cnt += 1
            }
        }
        return (CGFloat(rSum / cnt), CGFloat(gSum / cnt), CGFloat(bSum / cnt))
    }
}

@main
enum SmartInspectorScene {
    static func main() {
        let artImg  = loadAssetImage("assets/coastal_sunset.jpg", fallbackTop: (30, 41, 82), fallbackBot: (245, 158, 11))
        let sampler = BitmapSampler(artImg)
        let artR    = CGRect(x: 340, y: 122, width: 1240, height: 560)

        let pins: [(name: String, altName: String, uv0: CGPoint, uv1: CGPoint)] = [
            ("Twilight", "Twilight", CGPoint(x: 0.22, y: 0.14), CGPoint(x: 0.22, y: 0.14)),
            ("Violet",   "Violet",   CGPoint(x: 0.84, y: 0.28), CGPoint(x: 0.84, y: 0.28)),
            ("Coral",    "Sunburst", CGPoint(x: 0.56, y: 0.36), CGPoint(x: 0.71, y: 0.47)),
            ("Pavilion", "Pavilion", CGPoint(x: 0.33, y: 0.60), CGPoint(x: 0.33, y: 0.60)),
            ("Fjord",    "Fjord",    CGPoint(x: 0.56, y: 0.80), CGPoint(x: 0.56, y: 0.80)),
        ]

        DemoRenderer.run(
            title: "04_smart_inspector_tune",
            timeline: timeline04,
            outMP4: "output/04_smart_inspector_tune.mp4",
            outGIF: "demos/04_smart_inspector_tune.gif",
            foleyEvents: [.softTick(0.28), .softTick(0.42), .softTick(0.56), .click(2.12), .softTick(3.18)]
        ) { ctx, t in
            ctx.setFillColor(rgba(244, 245, 248, 1)); ctx.fill(CGRect(x: 0, y: 0, width: 1920, height: 1080))
            ctx.saveGState(); camera04.apply(ctx, t: t)

            let shellR = CGRect(x: 300, y: 60, width: 1320, height: 960)
            cardRR(ctx, shellR, 30, fill: rgba(255, 255, 255, 1), border: rgba(226, 232, 240, 0.95), blur: 44, sy: 20, sa: 0.09)
            drawOpticalText(ctx, "OPTICAL PALETTE INSPECTOR", x: shellR.minX + 42, cy: shellR.minY + 34, font: makeFont(13, .bold, mono: true), color: rgba(100, 116, 139, 1))
            drawOpticalText(ctx, "Sample colors   /   HEX", x: shellR.maxX - 42, cy: shellR.minY + 34, font: makeFont(13, .medium), color: rgba(148, 163, 184, 1), align: .right)

            // High-Res Coastal Sunset Editorial Artwork
            drawAspectFillImage(ctx, artImg, in: artR, radius: 22)
            strokeRR(ctx, artR, 22, rgba(15, 23, 42, 0.08), 1.2)

            let tuneP = t < 3.60 ? easeInOutCubic(prog(t, 2.15, 3.20)) : 1.0 - easeInOutCubic(prog(t, 3.78, 4.72))

            // Map display positions through the same centered aspect-fill crop as the loupe.
            let scale = max(artR.width / CGFloat(artImg.width), artR.height / CGFloat(artImg.height))
            let visibleU = artR.width / (CGFloat(artImg.width) * scale)
            let visibleV = artR.height / (CGFloat(artImg.height) * scale)
            var sampledColors: [RGBTuple] = []
            var loupeCenters: [CGPoint] = []
            for p in pins {
                let u = lerpCG(p.uv0.x, p.uv1.x, tuneP)
                let v = lerpCG(p.uv0.y, p.uv1.y, tuneP)
                sampledColors.append(sampler.sample(u: 0.5 + (u - 0.5) * visibleU, v: 0.5 + (v - 0.5) * visibleV))
                loupeCenters.append(CGPoint(x: artR.minX + u * artR.width, y: artR.minY + v * artR.height))
            }

            // 5 Optical Glass Sampling Loupes (Active Loupe #3 renders 2.2x magnified lens interior!)
            for i in 0..<pins.count {
                let pop = easeOutBack(prog(t, 0.16 + Double(i) * 0.12, 0.52 + Double(i) * 0.12))
                guard pop > 0.01 else { continue }
                let pt = loupeCenters[i], col = sampledColors[i]
                let isDragging = (i == 2 && tuneP > 0.02)
                let rad: CGFloat = (isDragging ? 34 : 20) * CGFloat(pop)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: rgba(0, 0, 0, 0.38))
                ctx.setFillColor(rgba(255, 255, 255, 0.98))
                ctx.fillEllipse(in: CGRect(x: pt.x - rad, y: pt.y - rad, width: rad * 2, height: rad * 2))
                ctx.restoreGState()

                if isDragging {
                    // Magnified artwork lens inside active loupe + sampled color ring
                    let innerR = CGRect(x: pt.x - rad * 0.80, y: pt.y - rad * 0.80, width: rad * 1.60, height: rad * 1.60)
                    ctx.saveGState()
                    ctx.addEllipse(in: innerR); ctx.clip()
                    let zoomArtR = CGRect(x: pt.x - (pt.x - artR.minX) * 2.2, y: pt.y - (pt.y - artR.minY) * 2.2,
                                          width: artR.width * 2.2, height: artR.height * 2.2)
                    drawAspectFillImage(ctx, artImg, in: zoomArtR)
                    ctx.restoreGState()
                    ctx.setStrokeColor(rgba(col.0, col.1, col.2, 1)); ctx.setLineWidth(4.5)
                    ctx.strokeEllipse(in: innerR)
                } else {
                    ctx.setFillColor(rgba(col.0, col.1, col.2, 1))
                    ctx.fillEllipse(in: CGRect(x: pt.x - rad * 0.72, y: pt.y - rad * 0.72, width: rad * 1.44, height: rad * 1.44))
                }
                ctx.setFillColor(rgba(255, 255, 255, 0.95))
                ctx.fillEllipse(in: CGRect(x: pt.x - 2.5, y: pt.y - 2.5, width: 5, height: 5))
            }

            // 5 Tactile Swatch Cards Below
            let swW: CGFloat = 230, swH: CGFloat = 248, gap: CGFloat = 22.5, swY: CGFloat = artR.maxY + 38
            for i in 0..<pins.count {
                let p = easeOutQuart(prog(t, 0.38 + Double(i) * 0.12, 0.80 + Double(i) * 0.12))
                let col = sampledColors[i]
                let hexStr = String(format: "#%02X%02X%02X", Int(round(col.0)), Int(round(col.1)), Int(round(col.2)))
                let r = CGRect(x: artR.minX + CGFloat(i) * (swW + gap), y: swY + lerpCG(26, 0, p), width: swW, height: swH)
                let isAct = (i == 2 && tuneP > 0.02)

                ctx.saveGState(); ctx.setAlpha(CGFloat(p))
                cardRR(ctx, r, 20, fill: rgba(255, 255, 255, 1),
                       border: isAct ? rgba(15, 23, 42, 0.9) : rgba(226, 232, 240, 0.95),
                       blur: isAct ? 28 : 16, sy: isAct ? 14 : 8, sa: isAct ? 0.18 : 0.07)
                if isAct { strokeRR(ctx, r, 20, rgba(15, 23, 42, 0.9), 2.4) }
                fillRR(ctx, CGRect(x: r.minX + 10, y: r.minY + 10, width: r.width - 20, height: 162), 14, rgba(col.0, col.1, col.2, 1))

                let label = (i == 2 && tuneP > 0.45) ? pins[i].altName : pins[i].name
                drawOpticalText(ctx, label,  x: r.minX + 18, cy: r.maxY - 48, font: makeFont(17, .semibold), color: rgba(15, 23, 42, 1))
                drawOpticalText(ctx, hexStr, x: r.minX + 18, cy: r.maxY - 24, font: makeFont(13.5, .semibold, mono: true), color: rgba(100, 116, 139, 1))
                ctx.restoreGState()
            }

            let curIn = easeOutQuart(prog(t, 1.45, 1.95))
            let curOut = 1.0 - easeInOutCubic(prog(t, 4.55, 5.00))
            let lp = loupeCenters[2]
            let curPt = CGPoint(x: lerpCG(pins[2].uv0.x * artR.width + artR.minX + 140, lp.x + 6, curIn),
                                y: lerpCG(pins[2].uv0.y * artR.height + artR.minY + 110, lp.y + 6, curIn))
            drawCursor(ctx, at: curPt, dip: (t >= 2.10 && t <= 3.25) ? 0.85 : 0, clickTimes: [2.12], t: t, alpha: CGFloat(min(curIn, curOut)))
            ctx.restoreGState()
        }
    }
}
