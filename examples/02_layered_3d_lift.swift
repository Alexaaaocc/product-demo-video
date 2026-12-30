import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import AVFoundation
import AppKit

// ============================================================================
// Portfolio 02 — 3D Layered Lift Animation (Cream Editorial Lab Aesthetic)
// Flat schematic -> tilts into 34° isometric pseudo-3D -> 4 independent layers
// lift with synced depth shadows -> settles cleanly back (4.80s Seamless Loop)
// ============================================================================

let W = 1920, H = 1080, FPS = 60
let DURATION: Double = 4.80
let TOTAL_FRAMES = Int(round(DURATION * Double(FPS)))

let baseDir = "/Users/f/.gemini/antigravity/scratch/portfolio-showcase"
let outMP4  = "\(baseDir)/output/02_layered_3d_lift.mp4"
let outGIF  = "\(baseDir)/web/02_layered_3d_lift.gif"
let cs = CGColorSpaceCreateDeviceRGB()

@inline(__always) func clamp01(_ x: Double) -> Double { min(1.0, max(0.0, x)) }
@inline(__always) func prog(_ t: Double, _ a: Double, _ b: Double) -> Double { b > a ? clamp01((t - a) / (b - a)) : (t >= b ? 1 : 0) }
@inline(__always) func lerpCG(_ a: CGFloat, _ b: CGFloat, _ p: Double) -> CGFloat { a + (b - a) * CGFloat(p) }
func easeInOutCubic(_ x: Double) -> Double { let t = clamp01(x); return t < 0.5 ? 4*t*t*t : 1 - pow(-2*t + 2, 3)/2 }
func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor { CGColor(colorSpace: cs, components: [r/255, g/255, b/255, a])! }
func makeFont(_ s: CGFloat, _ w: NSFont.Weight = .regular) -> CTFont { NSFont.systemFont(ofSize: s, weight: w) as CTFont }
func rrect(_ r: CGRect, _ rad: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: min(rad, r.width/2), cornerHeight: min(rad, r.height/2), transform: nil) }

func drawText(_ ctx: CGContext, _ s: String, x: CGFloat, cy: CGFloat, font: CTFont, color: CGColor, center: Bool = true) {
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color]))
    let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)), capH = CTFontGetCapHeight(font)
    ctx.saveGState(); ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: center ? x - w/2 : x, y: cy + capH/2); CTLineDraw(line, ctx); ctx.restoreGState()
}

// Smooth symmetric isometric tilt transform centered at (960, 560)
func applyIso(_ ctx: CGContext, tiltP: Double, liftY: CGFloat) {
    let scaleY = lerpCG(1.0, 0.58, tiltP)
    let rot    = lerpCG(0.0, -0.46, tiltP)
    let shearX = lerpCG(0.0, 0.32, tiltP)
    ctx.translateBy(x: 960, y: 570 - liftY)
    ctx.scaleBy(x: 1.0, y: scaleY)
    ctx.concatenate(CGAffineTransform(a: 1, b: 0, c: shearX, d: 1, tx: 0, ty: 0))
    ctx.rotate(by: rot)
    ctx.translateBy(x: -960, y: -570)
}

func drawLayerPlane(_ ctx: CGContext, tiltP: Double, liftY: CGFloat, shadowAlpha: CGFloat, drawContent: (CGContext) -> Void) {
    ctx.saveGState()
    applyIso(ctx, tiltP: tiltP, liftY: liftY)
    if shadowAlpha > 0.01 {
        ctx.setShadow(offset: CGSize(width: 0, height: -max(8, liftY * 0.35)), blur: max(14, liftY * 0.45), color: rgba(30, 41, 59, shadowAlpha))
    }
    drawContent(ctx)
    ctx.restoreGState()
}

func drawFrame(_ ctx: CGContext, t: Double) {
    // Warm cream laboratory backdrop
    let bg = CGGradient(colorsSpace: cs, colors: [rgba(248, 246, 241, 1.0), rgba(238, 235, 227, 1.0)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: H), options: [])

    // Subtle editorial header
    drawText(ctx, "LAYERED ARCHITECTURE · 34° LIFT", x: 960, cy: 76, font: makeFont(15, .semibold), color: rgba(120, 113, 108, 0.85))

    // Symmetric tilt & lift curves (0 -> tilt -> lift -> hold -> lower -> untilt = seamless loop!)
    let tiltP = t < 2.40 ? easeInOutCubic(prog(t, 0.25, 1.05)) : 1.0 - easeInOutCubic(prog(t, 3.65, 4.45))
    let liftP = t < 2.40 ? easeInOutCubic(prog(t, 0.90, 1.80)) : 1.0 - easeInOutCubic(prog(t, 2.95, 3.80))

    let planeR = CGRect(x: 960 - 340, y: 570 - 230, width: 680, height: 460)

    // Layer 0: Base Coordinate Substrate
    drawLayerPlane(ctx, tiltP: tiltP, liftY: lerpCG(0, -110, liftP), shadowAlpha: 0.14) { c in
        c.addPath(rrect(planeR, 26)); c.setFillColor(rgba(255, 255, 255, 0.96)); c.fillPath()
        c.setStrokeColor(rgba(214, 211, 209, 1.0)); c.setLineWidth(2.0); c.addPath(rrect(planeR, 26)); c.strokePath()
        // Fine technical grid
        c.setStrokeColor(rgba(226, 232, 240, 0.75)); c.setLineWidth(1.0)
        for gx in stride(from: planeR.minX + 40, to: planeR.maxX, by: 40) { c.move(to: CGPoint(x: gx, y: planeR.minY + 18)); c.addLine(to: CGPoint(x: gx, y: planeR.maxY - 18)) }
        for gy in stride(from: planeR.minY + 40, to: planeR.maxY, by: 40) { c.move(to: CGPoint(x: planeR.minX + 18, y: gy)); c.addLine(to: CGPoint(x: planeR.maxX - 18, y: gy)) }
        c.strokePath()
    }

    // Layer 1: Primary Structural Modules (Slate-Blue & Terracotta)
    drawLayerPlane(ctx, tiltP: tiltP, liftY: lerpCG(0, -10, liftP), shadowAlpha: CGFloat(0.06 + 0.14 * liftP)) { c in
        c.addPath(rrect(planeR, 26)); c.setFillColor(rgba(255, 255, 255, CGFloat(0.25 + 0.55 * liftP))); c.fillPath()
        c.setStrokeColor(rgba(148, 163, 184, CGFloat(0.45 * liftP))); c.setLineWidth(1.5); c.addPath(rrect(planeR, 26)); c.strokePath()
        // 3 geometric architectural blocks
        let b1 = CGRect(x: planeR.minX + 70, y: planeR.minY + 95, width: 170, height: 270)
        let b2 = CGRect(x: planeR.midX - 75, y: planeR.minY + 135, width: 170, height: 190)
        let b3 = CGRect(x: planeR.maxX - 210, y: planeR.minY + 80, width: 145, height: 300)
        c.setFillColor(rgba(59, 130, 246, 0.18)); c.addPath(rrect(b1, 18)); c.fillPath()
        c.setStrokeColor(rgba(37, 99, 235, 0.85)); c.setLineWidth(2.4); c.addPath(rrect(b1, 18)); c.strokePath()
        c.setFillColor(rgba(249, 115, 22, 0.18)); c.addPath(rrect(b2, 18)); c.fillPath()
        c.setStrokeColor(rgba(234, 88, 12, 0.88)); c.setLineWidth(2.4); c.addPath(rrect(b2, 18)); c.strokePath()
        c.setFillColor(rgba(16, 185, 129, 0.18)); c.addPath(rrect(b3, 18)); c.fillPath()
        c.setStrokeColor(rgba(5, 150, 105, 0.88)); c.setLineWidth(2.4); c.addPath(rrect(b3, 18)); c.strokePath()
    }

    // Layer 2: Signal Flow Connectors & Nodes
    drawLayerPlane(ctx, tiltP: tiltP, liftY: lerpCG(0, 95, liftP), shadowAlpha: CGFloat(0.16 * liftP)) { c in
        c.addPath(rrect(planeR, 26)); c.setFillColor(rgba(255, 255, 255, CGFloat(0.42 * liftP))); c.fillPath()
        c.setStrokeColor(rgba(148, 163, 184, CGFloat(0.45 * liftP))); c.setLineWidth(1.5); c.addPath(rrect(planeR, 26)); c.strokePath()
        // Smooth wave signal path connecting the 3 modules
        c.setStrokeColor(rgba(15, 23, 42, 0.92)); c.setLineWidth(4.0); c.setLineCap(.round)
        c.move(to: CGPoint(x: planeR.minX + 155, y: planeR.midY))
        c.addCurve(to: CGPoint(x: planeR.midX + 10, y: planeR.midY), control1: CGPoint(x: planeR.minX + 240, y: planeR.midY - 70), control2: CGPoint(x: planeR.midX - 70, y: planeR.midY + 70))
        c.addCurve(to: CGPoint(x: planeR.maxX - 138, y: planeR.midY), control1: CGPoint(x: planeR.midX + 90, y: planeR.midY - 70), control2: CGPoint(x: planeR.maxX - 220, y: planeR.midY + 70))
        c.strokePath()
        for cx in [planeR.minX + 155, planeR.midX + 10, planeR.maxX - 138] {
            c.setFillColor(rgba(255, 255, 255, 1.0)); c.fillEllipse(in: CGRect(x: cx - 16, y: planeR.midY - 16, width: 32, height: 32))
            c.setStrokeColor(rgba(37, 99, 235, 1.0)); c.setLineWidth(4.0); c.strokeEllipse(in: CGRect(x: cx - 16, y: planeR.midY - 16, width: 32, height: 32))
        }
    }

    // Layer 3: Floating Typography & Annotation Badges
    drawLayerPlane(ctx, tiltP: tiltP, liftY: lerpCG(0, 200, liftP), shadowAlpha: CGFloat(0.18 * liftP)) { c in
        c.addPath(rrect(planeR, 26)); c.setFillColor(rgba(255, 255, 255, CGFloat(0.32 * liftP))); c.fillPath()
        c.setStrokeColor(rgba(59, 130, 246, CGFloat(0.45 * liftP))); c.setLineWidth(1.5); c.addPath(rrect(planeR, 26)); c.strokePath()
        let labels = [("01 · Input", planeR.minX + 155, rgba(37, 99, 235, 1.0)), ("02 · Transform", planeR.midX + 10, rgba(234, 88, 12, 1.0)), ("03 · Output", planeR.maxX - 138, rgba(5, 150, 105, 1.0))]
        for (txt, lx, col) in labels {
            let pr = CGRect(x: lx - 66, y: planeR.minY + 34, width: 132, height: 38)
            c.setFillColor(col); c.addPath(rrect(pr, 19)); c.fillPath()
            drawText(c, txt, x: pr.midX, cy: pr.midY, font: makeFont(15, .semibold), color: rgba(255, 255, 255, 1.0))
        }
    }

    // Side layer callout indicators (fade in only while lifted!)
    if liftP > 0.05 {
        ctx.saveGState(); ctx.setAlpha(CGFloat(liftP))
        let names = ["Layer 4 · Annotations", "Layer 3 · Signal Vectors", "Layer 2 · Core Modules", "Layer 1 · Base Substrate"]
        let ys: [CGFloat] = [340, 445, 550, 655]
        for (i, name) in names.enumerated() {
            drawText(ctx, name, x: 1460, cy: ys[i], font: makeFont(16, .semibold), color: rgba(51, 65, 85, 0.9), center: false)
        }
        ctx.restoreGState()
    }
}

let outURL = URL(fileURLWithPath: outMP4)
try? FileManager.default.removeItem(at: outURL)
let writer = try AVAssetWriter(outputURL: outURL, fileType: .mp4)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
    AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 20_000_000, AVVideoMaxKeyFrameIntervalKey: 120, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel]
])
input.expectsMediaDataInRealTime = false
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H
])
writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
let pool = adaptor.pixelBufferPool!

let gw = 640, gh = 360, gifStep = 3
let gifDest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outGIF) as CFURL, UTType.gif.identifier as CFString, TOTAL_FRAMES / gifStep, nil)!
CGImageDestinationSetProperties(gifDest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
let gifFrameProps = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: Double(gifStep) / Double(FPS), kCGImagePropertyGIFUnclampedDelayTime: Double(gifStep) / Double(FPS)]] as CFDictionary

for f in 0..<TOTAL_FRAMES {
    autoreleasepool {
        while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
        var pbOpt: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pbOpt)
        guard let pb = pbOpt else { return }
        CVPixelBufferLockBaseAddress(pb, [])
        let ctx = CGContext(data: CVPixelBufferGetBaseAddress(pb)!, width: W, height: H, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pb), space: cs, bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)!
        ctx.translateBy(x: 0, y: CGFloat(H)); ctx.scaleBy(x: 1, y: -1)
        drawFrame(ctx, t: Double(f) / Double(FPS))
        if f % gifStep == 0, let fullImg = ctx.makeImage() {
            let gctx = CGContext(data: nil, width: gw, height: gh, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            gctx.interpolationQuality = .high; gctx.draw(fullImg, in: CGRect(x: 0, y: 0, width: gw, height: gh))
            if let gImg = gctx.makeImage() { CGImageDestinationAddImage(gifDest, gImg, gifFrameProps) }
        }
        CVPixelBufferUnlockBaseAddress(pb, [])
        adaptor.append(pb, withPresentationTime: CMTime(value: Int64(f), timescale: Int32(FPS)))
    }
}
input.markAsFinished()
let sem = DispatchSemaphore(value: 0); writer.finishWriting { sem.signal() }; sem.wait()
CGImageDestinationFinalize(gifDest)
print("OK 02_layered_3d_lift")
