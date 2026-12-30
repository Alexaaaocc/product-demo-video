import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import AVFoundation
import AppKit

// ============================================================================
// Portfolio 04 — Smart Palette Extractor (Atmospheric Alpine Sunset Edition!)
// Procedural Apple-Wallpaper-grade Alpine Sunset landscape -> 5 precision
// glass eyedropper loupes extract 5 authentic swatches + color names + HEX ->
// Live loupe drag across sky smoothly tunes swatch #3 in real time (5.20s Loop)
// ============================================================================

let W = 1920, H = 1080, FPS = 60
let DURATION: Double = 5.20
let TOTAL_FRAMES = Int(round(DURATION * Double(FPS)))

let baseDir = "/Users/f/.gemini/antigravity/scratch/portfolio-showcase"
let outMP4  = "\(baseDir)/output/04_smart_palette.mp4"
let outGIF  = "\(baseDir)/web/04_smart_palette.gif"
let cs = CGColorSpaceCreateDeviceRGB()

@inline(__always) func clamp01(_ x: Double) -> Double { min(1.0, max(0.0, x)) }
@inline(__always) func prog(_ t: Double, _ a: Double, _ b: Double) -> Double { b > a ? clamp01((t - a) / (b - a)) : (t >= b ? 1 : 0) }
@inline(__always) func lerpCG(_ a: CGFloat, _ b: CGFloat, _ p: Double) -> CGFloat { a + (b - a) * CGFloat(p) }
func easeOutQuart(_ x: Double) -> Double { let t = clamp01(x); return 1 - pow(1 - t, 4) }
func easeOutBack(_ x: Double) -> Double { let t = clamp01(x), c1 = 1.70158, c3 = c1 + 1; return 1 + c3*pow(t-1,3) + c1*pow(t-1,2) }
func easeInOutCubic(_ x: Double) -> Double { let t = clamp01(x); return t < 0.5 ? 4*t*t*t : 1 - pow(-2*t + 2, 3)/2 }
func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor { CGColor(colorSpace: cs, components: [r/255, g/255, b/255, a])! }
func mixRGB(_ c0: (CGFloat,CGFloat,CGFloat), _ c1: (CGFloat,CGFloat,CGFloat), _ p: Double) -> (CGFloat,CGFloat,CGFloat) {
    let f = CGFloat(clamp01(p))
    return (c0.0+(c1.0-c0.0)*f, c0.1+(c1.1-c0.1)*f, c0.2+(c1.2-c0.2)*f)
}
func makeFont(_ s: CGFloat, _ w: NSFont.Weight = .regular) -> CTFont { NSFont.systemFont(ofSize: s, weight: w) as CTFont }
func rrect(_ r: CGRect, _ rad: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: min(rad, r.width/2), cornerHeight: min(rad, r.height/2), transform: nil) }
func drawText(_ ctx: CGContext, _ s: String, x: CGFloat, cy: CGFloat, font: CTFont, color: CGColor, center: Bool = true) {
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color]))
    let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)), capH = CTFontGetCapHeight(font)
    ctx.saveGState(); ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: center ? x - w/2 : x, y: cy + capH/2); CTLineDraw(line, ctx); ctx.restoreGState()
}

// Pre-bake atmospheric Alpine Sunset editorial illustration once at startup!
let artR = CGRect(x: 340, y: 122, width: 1240, height: 560)

func bakeAlpineSunset() -> CGImage {
    let w = Int(artR.width), h = Int(artR.height)
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: 1, y: -1)

    // 1. Rich twilight-to-amber sky gradient
    let sky = CGGradient(colorsSpace: cs, colors: [
        rgba(24, 34, 68, 1.0),    // Deep Twilight Indigo
        rgba(86, 62, 134, 1.0),   // Horizon Violet
        rgba(222, 102, 82, 1.0),  // Sunset Coral
        rgba(247, 178, 103, 1.0)  // Warm Golden Glow
    ] as CFArray, locations: [0.0, 0.34, 0.66, 0.90])!
    c.drawLinearGradient(sky, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: CGFloat(h) * 0.72), options: [.drawsAfterEndLocation])

    // 2. Luminous setting sun + atmospheric radial halo
    let sunCenter = CGPoint(x: CGFloat(w) * 0.60, y: CGFloat(h) * 0.44)
    let halo = CGGradient(colorsSpace: cs, colors: [rgba(255, 241, 198, 0.92), rgba(247, 178, 103, 0.35), rgba(247, 178, 103, 0.0)] as CFArray, locations: [0, 0.4, 1])!
    c.drawRadialGradient(halo, startCenter: sunCenter, startRadius: 10, endCenter: sunCenter, endRadius: 260, options: [])
    c.setFillColor(rgba(255, 248, 224, 0.96))
    c.fillEllipse(in: CGRect(x: sunCenter.x - 56, y: sunCenter.y - 56, width: 112, height: 112))

    // Helper for crisp layered mountain silhouettes
    func drawRidge(_ pts: [(CGFloat, CGFloat)], color: CGColor) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: CGFloat(h)))
        for (px, py) in pts { p.addLine(to: CGPoint(x: px * CGFloat(w), y: py * CGFloat(h))) }
        p.addLine(to: CGPoint(x: CGFloat(w), y: CGFloat(h))); p.closeSubpath()
        c.addPath(p); c.setFillColor(color); c.fillPath()
    }

    // 3. Four atmospheric perspective mountain ridges
    drawRidge([(0, 0.56), (0.14, 0.42), (0.28, 0.52), (0.45, 0.35), (0.64, 0.50), (0.82, 0.36), (1.0, 0.48)], color: rgba(128, 86, 138, 0.78))
    drawRidge([(0, 0.64), (0.18, 0.49), (0.34, 0.59), (0.54, 0.44), (0.74, 0.58), (0.90, 0.45), (1.0, 0.56)], color: rgba(68, 56, 104, 0.88))
    drawRidge([(0, 0.72), (0.12, 0.60), (0.30, 0.68), (0.48, 0.57), (0.68, 0.69), (0.86, 0.58), (1.0, 0.68)], color: rgba(34, 52, 82, 0.95))

    // 4. Fjord reflection water plane at bottom
    let waterR = CGRect(x: 0, y: CGFloat(h) * 0.72, width: CGFloat(w), height: CGFloat(h) * 0.28)
    let waterG = CGGradient(colorsSpace: cs, colors: [rgba(42, 138, 138, 0.95), rgba(20, 48, 72, 1.0)] as CFArray, locations: [0, 1])!
    c.saveGState(); c.clip(to: waterR)
    c.drawLinearGradient(waterG, start: CGPoint(x: 0, y: waterR.minY), end: CGPoint(x: 0, y: waterR.maxY), options: [])
    // Golden sun shimmer ripples on water
    for i in 0..<9 {
        let ry = waterR.minY + 12 + CGFloat(i) * 16
        let rw = max(24, 150 - CGFloat(i) * 14)
        c.setFillColor(rgba(255, 224, 150, CGFloat(0.45 - Double(i)*0.04)))
        c.addPath(rrect(CGRect(x: sunCenter.x - rw/2, y: ry, width: rw, height: 4), 2)); c.fillPath()
    }
    c.restoreGState()

    // Subtle delicate stars in upper twilight sky
    for (sx, sy, sr) in [(0.12,0.12,2.0),(0.24,0.18,1.5),(0.38,0.09,2.2),(0.78,0.14,1.8),(0.89,0.20,2.0),(0.52,0.15,1.4)] as [(CGFloat,CGFloat,CGFloat)] {
        c.setFillColor(rgba(255, 255, 255, 0.72))
        c.fillEllipse(in: CGRect(x: sx*CGFloat(w), y: sy*CGFloat(h), width: sr*2, height: sr*2))
    }
    return c.makeImage()!
}

let alpineImg = bakeAlpineSunset()

let swatches: [(name: String, rgb: (CGFloat,CGFloat,CGFloat), pin: CGPoint)] = [
    ("Twilight", (24, 34, 68),    CGPoint(x: artR.minX + 180, y: artR.minY + 92)),
    ("Dusk",     (96, 68, 140),   CGPoint(x: artR.minX + 410, y: artR.minY + 215)),
    ("Coral",    (222, 102, 82),  CGPoint(x: artR.minX + 610, y: artR.minY + 250)),
    ("Amber",    (247, 178, 103), CGPoint(x: artR.minX + 860, y: artR.minY + 245)),
    ("Fjord",    (42, 138, 138),  CGPoint(x: artR.minX + 1040, y: artR.minY + 465)),
]

func drawCursor(_ ctx: CGContext, _ pt: CGPoint, _ pressed: Double, _ alpha: CGFloat) {
    guard alpha > 0.01 else { return }
    ctx.saveGState(); ctx.setAlpha(alpha)
    ctx.translateBy(x: pt.x, y: pt.y); let sc = CGFloat(1 - 0.14 * pressed); ctx.scaleBy(x: sc, y: sc)
    let p = CGMutablePath()
    p.move(to: .zero); p.addLine(to: CGPoint(x: 0, y: 24)); p.addLine(to: CGPoint(x: 5.8, y: 18.6))
    p.addLine(to: CGPoint(x: 10.6, y: 28)); p.addLine(to: CGPoint(x: 14, y: 26.2))
    p.addLine(to: CGPoint(x: 9.2, y: 16.8)); p.addLine(to: CGPoint(x: 16.8, y: 16.8)); p.closeSubpath()
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 7, color: rgba(0, 0, 0, 0.28))
    ctx.addPath(p); ctx.setFillColor(rgba(15, 23, 42, 1)); ctx.fillPath(); ctx.restoreGState()
    ctx.addPath(p); ctx.setStrokeColor(rgba(255, 255, 255, 1)); ctx.setLineWidth(2); ctx.setLineJoin(.round); ctx.strokePath()
    ctx.restoreGState()
}

func cameraState(_ t: Double) -> (cx: CGFloat, cy: CGFloat, zoom: CGFloat) {
    struct CamKF { let t: Double; let x: CGFloat; let y: CGFloat; let z: CGFloat }
    let kfs: [CamKF] = [
        CamKF(t: 0.00, x: 960,  y: 540, z: 1.00), // Full gallery shot as loupes & swatches pop in
        CamKF(t: 1.48, x: 960,  y: 540, z: 1.00),
        CamKF(t: 2.15, x: 970,  y: 632, z: 1.40), // Smooth zoom-in framing Loupe #3 + full Swatch #3
        CamKF(t: 3.15, x: 1068, y: 636, z: 1.44), // Live camera tracking as loupe glides to golden sun
        CamKF(t: 3.65, x: 1068, y: 636, z: 1.44), // Hold on Sunburst #FCD380 with full bottom margin
        CamKF(t: 4.88, x: 960,  y: 540, z: 1.00), // Smooth pull-back to wide shot for seamless loop
        CamKF(t: 5.20, x: 960,  y: 540, z: 1.00),
    ]
    for i in 0..<(kfs.count - 1) {
        let a = kfs[i], b = kfs[i + 1]
        if t >= a.t && t <= b.t {
            let p = easeInOutCubic(prog(t, a.t, b.t))
            return (lerpCG(a.x, b.x, p), lerpCG(a.y, b.y, p), lerpCG(a.z, b.z, p))
        }
    }
    return (960, 540, 1.0)
}

func drawFrame(_ ctx: CGContext, t: Double) {
    // Clean gallery backdrop (always fills viewport)
    ctx.setFillColor(rgba(244, 245, 248, 1.0)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))

    // Smooth camera zoom & tracking transform
    let cam = cameraState(t)
    ctx.saveGState()
    ctx.translateBy(x: CGFloat(W) / 2.0, y: CGFloat(H) / 2.0)
    ctx.scaleBy(x: cam.zoom, y: cam.zoom)
    ctx.translateBy(x: -cam.cx, y: -cam.cy)

    // Elevated white exhibition card
    let shellR = CGRect(x: 300, y: 60, width: 1320, height: 960)
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 44, color: rgba(15, 23, 42, 0.09))
    ctx.addPath(rrect(shellR, 30)); ctx.setFillColor(rgba(255, 255, 255, 1.0)); ctx.fillPath(); ctx.restoreGState()
    ctx.setStrokeColor(rgba(226, 232, 240, 0.9)); ctx.setLineWidth(1.2); ctx.addPath(rrect(shellR, 30)); ctx.strokePath()

    // Subtle card header
    drawText(ctx, "SMART PALETTE EXTRACTOR", x: shellR.minX + 40, cy: shellR.minY + 34, font: makeFont(13, .semibold), color: rgba(100, 116, 139, 0.9), center: false)
    drawText(ctx, "5 Harmonic Swatches · Live Sample", x: shellR.maxX - 40 - 210, cy: shellR.minY + 34, font: makeFont(13, .medium), color: rgba(148, 163, 184, 1.0), center: false)

    // Draw pre-baked Alpine Sunset artwork
    ctx.saveGState(); ctx.addPath(rrect(artR, 20)); ctx.clip()
    ctx.translateBy(x: artR.minX, y: artR.maxY); ctx.scaleBy(x: 1, y: -1)
    ctx.draw(alpineImg, in: CGRect(x: 0, y: 0, width: artR.width, height: artR.height))
    ctx.restoreGState()

    // Live eyedropper drag on Swatch #2 (Coral -> Golden Sun -> back to Coral for seamless loop!)
    let tuneP = t < 3.60 ? easeInOutCubic(prog(t, 2.15, 3.15)) : 1.0 - easeInOutCubic(prog(t, 3.75, 4.65))

    // 5 Precision Glass-Ring Sampling Loupes
    for (i, sw) in swatches.enumerated() {
        let p = easeOutBack(prog(t, 0.18 + Double(i)*0.14, 0.54 + Double(i)*0.14))
        guard p > 0.01 else { continue }
        var pt = sw.pin
        var col = sw.rgb
        if i == 2 {
            pt  = CGPoint(x: lerpCG(sw.pin.x, artR.minX + 744, tuneP), y: lerpCG(sw.pin.y, artR.minY + 245, tuneP))
            col = mixRGB(sw.rgb, (252, 211, 128), tuneP)
        }
        let isDragging = (i == 2 && tuneP > 0.02)
        let r: CGFloat = (isDragging ? 28 : 19) * CGFloat(p)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 14, color: rgba(0, 0, 0, 0.35))
        ctx.setFillColor(rgba(255, 255, 255, 0.96)); ctx.fillEllipse(in: CGRect(x: pt.x - r, y: pt.y - r, width: r*2, height: r*2))
        ctx.restoreGState()
        ctx.setFillColor(rgba(col.0, col.1, col.2, 1.0)); ctx.fillEllipse(in: CGRect(x: pt.x - r*0.72, y: pt.y - r*0.72, width: r*1.44, height: r*1.44))
        // Precision crosshair center dot
        ctx.setFillColor(rgba(255, 255, 255, 0.92)); ctx.fillEllipse(in: CGRect(x: pt.x - 2.5, y: pt.y - 2.5, width: 5, height: 5))
    }

    // 5 Bottom Tactile Swatch Cards with Color Name + Live HEX
    let swW: CGFloat = 230, swH: CGFloat = 248, gap: CGFloat = 22.5
    let swY: CGFloat = artR.maxY + 38
    for (i, sw) in swatches.enumerated() {
        let p = easeOutQuart(prog(t, 0.42 + Double(i)*0.14, 0.84 + Double(i)*0.14))
        let col = (i == 2) ? mixRGB(sw.rgb, (252, 211, 128), tuneP) : sw.rgb
        let hexStr = String(format: "#%02X%02X%02X", Int(round(col.0)), Int(round(col.1)), Int(round(col.2)))
        let r = CGRect(x: artR.minX + CGFloat(i)*(swW + gap), y: swY + lerpCG(26, 0, p), width: swW, height: swH)
        let isActive = (i == 2 && tuneP > 0.02)

        ctx.saveGState(); ctx.setAlpha(CGFloat(p))
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: isActive ? -14 : -8), blur: isActive ? 28 : 16, color: rgba(col.0, col.1, col.2, isActive ? 0.34 : 0.14))
        ctx.addPath(rrect(r, 20)); ctx.setFillColor(rgba(255, 255, 255, 1.0)); ctx.fillPath()
        ctx.restoreGState()
        ctx.setStrokeColor(isActive ? rgba(15, 23, 42, 0.85) : rgba(226, 232, 240, 0.95)); ctx.setLineWidth(isActive ? 2.4 : 1.2); ctx.addPath(rrect(r, 20)); ctx.strokePath()

        // Upper color chip
        let chipR = CGRect(x: r.minX + 10, y: r.minY + 10, width: r.width - 20, height: 162)
        ctx.addPath(rrect(chipR, 14)); ctx.setFillColor(rgba(col.0, col.1, col.2, 1.0)); ctx.fillPath()

        // Clean typographic footer
        drawText(ctx, (i == 2 && tuneP > 0.45) ? "Sunburst" : sw.name, x: r.minX + 18, cy: r.maxY - 48, font: makeFont(17, .semibold), color: rgba(15, 23, 42, 1.0), center: false)
        drawText(ctx, hexStr, x: r.minX + 18, cy: r.maxY - 24, font: makeFont(13.5, .medium), color: rgba(100, 116, 139, 1.0), center: false)
        ctx.restoreGState()
    }

    // Precision pointer cursor gripping Loupe #3 during the live sampling drag
    let curIn  = easeOutQuart(prog(t, 1.45, 1.95))
    let curOut = 1.0 - easeInOutCubic(prog(t, 4.55, 5.00))
    let curA   = CGFloat(min(curIn, curOut))
    let loupePt = CGPoint(x: lerpCG(swatches[2].pin.x, artR.minX + 744, tuneP), y: lerpCG(swatches[2].pin.y, artR.minY + 245, tuneP))
    let curPt   = CGPoint(x: lerpCG(swatches[2].pin.x + 140, loupePt.x + 4, curIn), y: lerpCG(swatches[2].pin.y + 110, loupePt.y + 4, curIn))
    let isPressed = (t >= 2.10 && t <= 3.22) ? 0.85 : 0.0
    drawCursor(ctx, curPt, isPressed, curA)

    ctx.restoreGState()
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
print("OK 04_smart_palette v2")
