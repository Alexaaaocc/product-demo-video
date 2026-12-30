import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import AVFoundation
import AppKit

// ============================================================================
// Portfolio 01 — Kinetic Brand Launch (Dark Apple Keynote Aesthetic)
// 100% De-branded Original Motion Graphics · 1920x1080 @ 60fps · 4.80s Loop
// ============================================================================

let W = 1920, H = 1080, FPS = 60
let DURATION: Double = 4.80
let TOTAL_FRAMES = Int(round(DURATION * Double(FPS)))

let baseDir = "/Users/f/.gemini/antigravity/scratch/portfolio-showcase"
let outMP4  = "\(baseDir)/output/01_kinetic_brand.mp4"
let outGIF  = "\(baseDir)/web/01_kinetic_brand.gif"
let cs = CGColorSpaceCreateDeviceRGB()

@inline(__always) func clamp01(_ x: Double) -> Double { min(1.0, max(0.0, x)) }
@inline(__always) func prog(_ t: Double, _ a: Double, _ b: Double) -> Double { b > a ? clamp01((t - a) / (b - a)) : (t >= b ? 1 : 0) }
@inline(__always) func lerpCG(_ a: CGFloat, _ b: CGFloat, _ p: Double) -> CGFloat { a + (b - a) * CGFloat(p) }
func easeOutQuart(_ x: Double) -> Double { let t = clamp01(x); return 1.0 - pow(1.0 - t, 4.0) }
func easeOutBack(_ x: Double) -> Double {
    let t = clamp01(x), c1 = 1.70158, c3 = c1 + 1.0
    return 1.0 + c3 * pow(t - 1.0, 3.0) + c1 * pow(t - 1.0, 2.0)
}
func easeInOutCubic(_ x: Double) -> Double { let t = clamp01(x); return t < 0.5 ? 4*t*t*t : 1 - pow(-2*t + 2, 3)/2 }
func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor { CGColor(colorSpace: cs, components: [r/255, g/255, b/255, a])! }
func makeFont(_ s: CGFloat, _ w: NSFont.Weight = .regular) -> CTFont { NSFont.systemFont(ofSize: s, weight: w) as CTFont }
func rrect(_ r: CGRect, _ rad: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: min(rad, r.width/2), cornerHeight: min(rad, r.height/2), transform: nil) }

func drawText(_ ctx: CGContext, _ s: String, x: CGFloat, cy: CGFloat, font: CTFont, color: CGColor, center: Bool = true, tracking: CGFloat = 0) {
    guard !s.isEmpty else { return }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color, .kern: tracking]))
    let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    let capH = CTFontGetCapHeight(font)
    ctx.saveGState()
    ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: center ? x - w/2 : x, y: cy + capH/2)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func drawFrame(_ ctx: CGContext, t: Double) {
    // Deep studio obsidian background
    ctx.setFillColor(rgba(9, 9, 13, 1.0))
    ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))

    // Ambient breathing aurora glow behind centerpiece
    let glowPhase = sin(t / DURATION * .pi * 2.0)
    let g1 = CGGradient(colorsSpace: cs, colors: [rgba(56, 189, 248, 0.22), rgba(99, 102, 241, 0.12), rgba(9, 9, 13, 0.0)] as CFArray, locations: [0.0, 0.45, 1.0])!
    ctx.drawRadialGradient(g1, startCenter: CGPoint(x: 960 + CGFloat(glowPhase * 90), y: 500), startRadius: 20, endCenter: CGPoint(x: 960, y: 520), endRadius: 720, options: [])

    // Subtle fine studio grid lines
    ctx.saveGState()
    ctx.setStrokeColor(rgba(255, 255, 255, 0.035)); ctx.setLineWidth(1.0)
    for x in stride(from: 120, to: W, by: 120) { ctx.move(to: CGPoint(x: x, y: 0)); ctx.addLine(to: CGPoint(x: x, y: H)) }
    for y in stride(from: 120, to: H, by: 120) { ctx.move(to: CGPoint(x: 0, y: y)); ctx.addLine(to: CGPoint(x: W, y: y)) }
    ctx.strokePath(); ctx.restoreGState()

    // Scene 1 (0.0 -> 2.15s): Elastic Kinetic Title Reveal
    if t < 2.25 {
        let outP = easeInOutCubic(prog(t, 1.75, 2.20))
        let alpha = 1.0 - outP
        if alpha > 0.005 {
            ctx.saveGState(); ctx.setAlpha(CGFloat(alpha))
            let p1 = easeOutBack(prog(t, 0.10, 0.65))
            let p2 = easeOutQuart(prog(t, 0.35, 0.90))
            let sc = lerpCG(1.0, 1.18, outP)
            ctx.translateBy(x: 960, y: 540); ctx.scaleBy(x: sc, y: sc); ctx.translateBy(x: -960, y: -540)

            // Top eyebrow pill
            let pillR = CGRect(x: 960 - 118, y: 368 + lerpCG(18, 0, p1), width: 236, height: 38)
            ctx.setFillColor(rgba(255, 255, 255, 0.08)); ctx.addPath(rrect(pillR, 19)); ctx.fillPath()
            ctx.setStrokeColor(rgba(148, 163, 184, 0.35)); ctx.setLineWidth(1.0); ctx.addPath(rrect(pillR, 19)); ctx.strokePath()
            drawText(ctx, "MOTION SYSTEMS · 60 FPS", x: 960, cy: pillR.midY, font: makeFont(13, .semibold), color: rgba(125, 211, 252, 1.0), tracking: 1.4)

            // Main kinetic headline
            let yMain = 500 + lerpCG(64, 0, p1)
            drawText(ctx, "Design in Motion.", x: 960, cy: yMain, font: makeFont(112, .bold), color: rgba(255, 255, 255, 1.0), tracking: -3.2)

            // Elastic underline beam
            let beamW = lerpCG(0, 420, p2)
            let beamR = CGRect(x: 960 - beamW/2, y: 584, width: beamW, height: 4)
            let bGrad = CGGradient(colorsSpace: cs, colors: [rgba(56, 189, 248, 0.0), rgba(56, 189, 248, 0.95), rgba(129, 140, 248, 0.95), rgba(129, 140, 248, 0.0)] as CFArray, locations: [0, 0.25, 0.75, 1])!
            ctx.saveGState(); ctx.addPath(rrect(beamR, 2)); ctx.clip()
            ctx.drawLinearGradient(bGrad, start: CGPoint(x: beamR.minX, y: beamR.midY), end: CGPoint(x: beamR.maxX, y: beamR.midY), options: [])
            ctx.restoreGState()

            // Subtitle
            ctx.saveGState(); ctx.setAlpha(CGFloat(p2 * alpha))
            drawText(ctx, "Deterministic UI · Kinetic Typography · 1080p60 Native Swift", x: 960, cy: 636, font: makeFont(26, .regular), color: rgba(148, 163, 184, 0.95), tracking: -0.2)
            ctx.restoreGState()
            ctx.restoreGState()
        }
    }

    // Scene 2 (1.85s -> 4.80s): Macro Frosted Composer Card Zoom-In + Typed Prompt + Clean Loop Out
    if t >= 1.85 {
        let inP = easeOutQuart(prog(t, 1.85, 2.45))
        let outP = easeInOutCubic(prog(t, 4.35, 4.78))
        let alpha = inP * (1.0 - outP)
        if alpha > 0.005 {
            ctx.saveGState(); ctx.setAlpha(CGFloat(alpha))
            let sc = lerpCG(0.86, 1.0, inP) * lerpCG(1.0, 0.94, outP)
            ctx.translateBy(x: 960, y: 540); ctx.scaleBy(x: sc, y: sc); ctx.translateBy(x: -960, y: -540)

            let cardR = CGRect(x: 960 - 520, y: 540 - 150, width: 1040, height: 300)
            // Outer neon rim glow
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 48, color: rgba(56, 189, 248, 0.26))
            ctx.addPath(rrect(cardR, 30)); ctx.setFillColor(rgba(22, 24, 34, 0.96)); ctx.fillPath()
            ctx.restoreGState()
            ctx.setStrokeColor(rgba(148, 163, 184, 0.28)); ctx.setLineWidth(1.5); ctx.addPath(rrect(cardR, 30)); ctx.strokePath()

            // Top macOS-style minimal dots + badge
            for (i, c) in [rgba(248,113,113,0.7), rgba(251,191,36,0.7), rgba(52,211,153,0.7)].enumerated() {
                ctx.setFillColor(c); ctx.fillEllipse(in: CGRect(x: cardR.minX + 28 + CGFloat(i*20), y: cardR.minY + 26, width: 10, height: 10))
            }
            drawText(ctx, "KINETIC COMPOSER", x: cardR.maxX - 96, cy: cardR.minY + 31, font: makeFont(12, .semibold), color: rgba(148, 163, 184, 0.7), tracking: 1.2)

            // Typed prompt inside macro dark composer
            let prompt = "Render crisp 60fps product motion graphics..."
            let n = Int(floor(Double(prompt.count) * prog(t, 2.35, 3.45)))
            let shown = String(prompt.prefix(n))
            let pFont = makeFont(34, .medium)
            drawText(ctx, shown, x: cardR.minX + 44, cy: cardR.midY - 8, font: pFont, color: rgba(248, 250, 252, 1.0), center: false, tracking: -0.4)
            let tw = CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: shown, attributes: [.font: pFont, .kern: -0.4])), nil, nil, nil))
            if sin(t * 10.0) > -0.15 {
                ctx.setFillColor(rgba(56, 189, 248, 1.0))
                ctx.fill(CGRect(x: cardR.minX + 46 + tw, y: cardR.midY - 26, width: 3.0, height: 36))
            }

            // Bottom animated progress bar + pill button
            let btnR = CGRect(x: cardR.maxX - 188, y: cardR.maxY - 72, width: 152, height: 48)
            let genP = easeOutQuart(prog(t, 3.55, 4.15))
            ctx.setFillColor(rgba(56, 189, 248, CGFloat(0.20 + 0.80 * genP)))
            ctx.addPath(rrect(btnR, 24)); ctx.fillPath()
            drawText(ctx, genP > 0.5 ? "Rendered ✓" : "Generate →", x: btnR.midX, cy: btnR.midY, font: makeFont(17, .semibold), color: genP > 0.5 ? rgba(9, 9, 13, 1.0) : rgba(248, 250, 252, 1.0))

            // Spec pills on bottom-left
            for (i, lbl) in ["1080p", "60 fps", "Vector UI"].enumerated() {
                let pr = CGRect(x: cardR.minX + 44 + CGFloat(i*104), y: cardR.maxY - 64, width: 92, height: 32)
                ctx.setFillColor(rgba(255, 255, 255, 0.06)); ctx.addPath(rrect(pr, 16)); ctx.fillPath()
                drawText(ctx, lbl, x: pr.midX, cy: pr.midY, font: makeFont(14, .medium), color: rgba(148, 163, 184, 0.9))
            }
            ctx.restoreGState()
        }
    }
}

// Encode MP4 + Web GIF directly!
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

// GIF destination (640x360 @ 20fps -> every 3rd frame)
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
            gctx.interpolationQuality = .high
            gctx.draw(fullImg, in: CGRect(x: 0, y: 0, width: gw, height: gh))
            if let gImg = gctx.makeImage() { CGImageDestinationAddImage(gifDest, gImg, gifFrameProps) }
        }
        CVPixelBufferUnlockBaseAddress(pb, [])
        adaptor.append(pb, withPresentationTime: CMTime(value: Int64(f), timescale: Int32(FPS)))
    }
}
input.markAsFinished()
let sem = DispatchSemaphore(value: 0); writer.finishWriting { sem.signal() }; sem.wait()
CGImageDestinationFinalize(gifDest)
print("OK 01_kinetic_brand")
