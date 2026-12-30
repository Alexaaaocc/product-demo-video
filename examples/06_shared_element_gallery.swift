import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import AVFoundation
import AppKit

// ============================================================================
// Portfolio 06 — Multi-Style Lightbox Gallery (6 Original Vector Art Styles)
// 3x2 frosted gallery wall showing the SAME geometric subject rendered in 6
// distinct visual styles (Flat, Isometric, Wireframe, Duotone, Glass, Editorial)
// Hover & shared-element hero click-to-zoom on 2 styles (5.20s Seamless Loop)
// ============================================================================

let W = 1920, H = 1080, FPS = 60
let DURATION: Double = 5.20
let TOTAL_FRAMES = Int(round(DURATION * Double(FPS)))

let baseDir = "/Users/f/.gemini/antigravity/scratch/portfolio-showcase"
let outMP4  = "\(baseDir)/output/06_style_lightbox_wall.mp4"
let outGIF  = "\(baseDir)/web/06_style_lightbox_wall.gif"
let cs = CGColorSpaceCreateDeviceRGB()

@inline(__always) func clamp01(_ x: Double) -> Double { min(1.0, max(0.0, x)) }
@inline(__always) func prog(_ t: Double, _ a: Double, _ b: Double) -> Double { b > a ? clamp01((t - a) / (b - a)) : (t >= b ? 1 : 0) }
@inline(__always) func lerpCG(_ a: CGFloat, _ b: CGFloat, _ p: Double) -> CGFloat { a + (b - a) * CGFloat(p) }
func lerpRect(_ a: CGRect, _ b: CGRect, _ p: Double) -> CGRect { CGRect(x: lerpCG(a.minX, b.minX, p), y: lerpCG(a.minY, b.minY, p), width: lerpCG(a.width, b.width, p), height: lerpCG(a.height, b.height, p)) }
func easeOutCubic(_ x: Double) -> Double { let t = clamp01(x); return 1 - pow(1 - t, 3) }
func easeOutQuart(_ x: Double) -> Double { let t = clamp01(x); return 1 - pow(1 - t, 4) }
func easeInOutCubic(_ x: Double) -> Double { let t = clamp01(x); return t < 0.5 ? 4*t*t*t : 1 - pow(-2*t + 2, 3)/2 }
func quad(_ p0: CGPoint, _ c: CGPoint, _ p1: CGPoint, _ t: Double) -> CGPoint { let u = CGFloat(1-t), v = CGFloat(t); return CGPoint(x: u*u*p0.x + 2*u*v*c.x + v*v*p1.x, y: u*u*p0.y + 2*u*v*c.y + v*v*p1.y) }
func dip(_ t: Double, _ tc: Double) -> Double { let dt = t - tc; if dt < 0 || dt > 0.20 { return 0 }; return dt < 0.07 ? easeOutCubic(dt/0.07) : 1 - easeOutCubic((dt-0.07)/0.13) }
func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor { CGColor(colorSpace: cs, components: [r/255, g/255, b/255, a])! }
func makeFont(_ s: CGFloat, _ w: NSFont.Weight = .regular) -> CTFont { NSFont.systemFont(ofSize: s, weight: w) as CTFont }
func rrect(_ r: CGRect, _ rad: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: min(rad, r.width/2), cornerHeight: min(rad, r.height/2), transform: nil) }
func drawText(_ ctx: CGContext, _ s: String, x: CGFloat, cy: CGFloat, font: CTFont, color: CGColor, center: Bool = true) {
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color]))
    let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)), capH = CTFontGetCapHeight(font)
    ctx.saveGState(); ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: center ? x - w/2 : x, y: cy + capH/2); CTLineDraw(line, ctx); ctx.restoreGState()
}
func drawCursor(_ ctx: CGContext, _ pt: CGPoint, _ d: Double) {
    ctx.saveGState(); ctx.translateBy(x: pt.x, y: pt.y); let sc = CGFloat(1 - 0.14*d); ctx.scaleBy(x: sc, y: sc)
    let p = CGMutablePath(); p.move(to: .zero); p.addLine(to: CGPoint(x:0,y:24)); p.addLine(to: CGPoint(x:5.8,y:18.6)); p.addLine(to: CGPoint(x:10.6,y:28)); p.addLine(to: CGPoint(x:14,y:26.2)); p.addLine(to: CGPoint(x:9.2,y:16.8)); p.addLine(to: CGPoint(x:16.8,y:16.8)); p.closeSubpath()
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width:0,height:-3), blur:7, color:rgba(0,0,0,0.25)); ctx.addPath(p); ctx.setFillColor(rgba(15,23,42,1)); ctx.fillPath(); ctx.restoreGState()
    ctx.addPath(p); ctx.setStrokeColor(rgba(255,255,255,1)); ctx.setLineWidth(2); ctx.setLineJoin(.round); ctx.strokePath(); ctx.restoreGState()
}

// 6 Original Procedural Vector Art Styles for the SAME geometric prism+orb subject!
let styleNames = ["Flat Vector", "Isometric 2.5D", "Blueprint Wire", "Duotone Print", "Frosted Glass", "Editorial Ink"]

func drawStyleArt(_ ctx: CGContext, idx: Int, in r: CGRect) {
    ctx.saveGState(); ctx.addPath(rrect(r, 14)); ctx.clip()
    let cx = r.midX, cy = r.midY, u = min(r.width, r.height) * 0.28

    switch idx {
    case 0: // Flat Vector
        ctx.setFillColor(rgba(239, 246, 255, 1)); ctx.fill(r)
        ctx.setFillColor(rgba(37, 99, 235, 1)); ctx.fillEllipse(in: CGRect(x: cx - u*1.1, y: cy - u*0.8, width: u*1.5, height: u*1.5))
        ctx.setFillColor(rgba(249, 115, 22, 1)); ctx.addPath(rrect(CGRect(x: cx - u*0.2, y: cy - u*0.5, width: u*1.3, height: u*1.3), u*0.2)); ctx.fillPath()
        ctx.setFillColor(rgba(16, 185, 129, 1)); ctx.fillEllipse(in: CGRect(x: cx - u*0.5, y: cy + u*0.1, width: u*0.85, height: u*0.85))
    case 1: // Isometric 2.5D Cube + Floating Orb
        let g = CGGradient(colorsSpace: cs, colors: [rgba(245, 243, 255, 1), rgba(224, 231, 255, 1)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(g, start: CGPoint(x: r.minX, y: r.minY), end: CGPoint(x: r.maxX, y: r.maxY), options: [])
        let top = CGMutablePath()
        top.move(to: CGPoint(x: cx, y: cy - u*1.0)); top.addLine(to: CGPoint(x: cx + u*0.95, y: cy - u*0.45)); top.addLine(to: CGPoint(x: cx, y: cy + u*0.1)); top.addLine(to: CGPoint(x: cx - u*0.95, y: cy - u*0.45)); top.closeSubpath()
        let left = CGMutablePath()
        left.move(to: CGPoint(x: cx - u*0.95, y: cy - u*0.45)); left.addLine(to: CGPoint(x: cx, y: cy + u*0.1)); left.addLine(to: CGPoint(x: cx, y: cy + u*1.1)); left.addLine(to: CGPoint(x: cx - u*0.95, y: cy + u*0.55)); left.closeSubpath()
        let right = CGMutablePath()
        right.move(to: CGPoint(x: cx + u*0.95, y: cy - u*0.45)); right.addLine(to: CGPoint(x: cx, y: cy + u*0.1)); right.addLine(to: CGPoint(x: cx, y: cy + u*1.1)); right.addLine(to: CGPoint(x: cx + u*0.95, y: cy + u*0.55)); right.closeSubpath()
        ctx.setFillColor(rgba(129, 140, 248, 1)); ctx.addPath(top); ctx.fillPath()
        ctx.setFillColor(rgba(79, 70, 229, 1)); ctx.addPath(left); ctx.fillPath()
        ctx.setFillColor(rgba(55, 48, 163, 1)); ctx.addPath(right); ctx.fillPath()
        ctx.setFillColor(rgba(56, 189, 248, 1)); ctx.fillEllipse(in: CGRect(x: cx + u*0.3, y: cy - u*1.15, width: u*0.65, height: u*0.65))
    case 2: // Blueprint Wireframe
        ctx.setFillColor(rgba(15, 23, 42, 1)); ctx.fill(r)
        ctx.setStrokeColor(rgba(56, 189, 248, 0.2)); ctx.setLineWidth(1)
        for gx in stride(from: r.minX, to: r.maxX, by: u*0.45) { ctx.move(to: CGPoint(x: gx, y: r.minY)); ctx.addLine(to: CGPoint(x: gx, y: r.maxY)) }
        for gy in stride(from: r.minY, to: r.maxY, by: u*0.45) { ctx.move(to: CGPoint(x: r.minX, y: gy)); ctx.addLine(to: CGPoint(x: r.maxX, y: gy)) }
        ctx.strokePath()
        ctx.setStrokeColor(rgba(56, 189, 248, 0.95)); ctx.setLineWidth(2.4)
        ctx.strokeEllipse(in: CGRect(x: cx - u*0.9, y: cy - u*0.9, width: u*1.8, height: u*1.8))
        ctx.stroke(CGRect(x: cx - u*0.65, y: cy - u*0.65, width: u*1.3, height: u*1.3))
        ctx.move(to: CGPoint(x: cx - u*1.1, y: cy)); ctx.addLine(to: CGPoint(x: cx + u*1.1, y: cy)); ctx.strokePath()
    case 3: // Duotone Print
        ctx.setFillColor(rgba(255, 247, 237, 1)); ctx.fill(r)
        ctx.setFillColor(rgba(234, 88, 12, 0.85)); ctx.fillEllipse(in: CGRect(x: cx - u*1.05, y: cy - u*0.75, width: u*1.5, height: u*1.5))
        ctx.setFillColor(rgba(15, 23, 42, 0.92)); ctx.fillEllipse(in: CGRect(x: cx - u*0.35, y: cy - u*0.75, width: u*1.5, height: u*1.5))
    case 4: // Frosted Glassmorphism
        let g = CGGradient(colorsSpace: cs, colors: [rgba(14, 165, 233, 1), rgba(99, 102, 241, 1), rgba(236, 72, 153, 1)] as CFArray, locations: [0, 0.5, 1])!
        ctx.drawLinearGradient(g, start: CGPoint(x: r.minX, y: r.minY), end: CGPoint(x: r.maxX, y: r.maxY), options: [])
        let gr = CGRect(x: cx - u*1.15, y: cy - u*0.75, width: u*2.3, height: u*1.5)
        ctx.addPath(rrect(gr, u*0.3)); ctx.setFillColor(rgba(255, 255, 255, 0.28)); ctx.fillPath()
        ctx.setStrokeColor(rgba(255, 255, 255, 0.72)); ctx.setLineWidth(2.0); ctx.addPath(rrect(gr, u*0.3)); ctx.strokePath()
        ctx.setFillColor(rgba(255, 255, 255, 0.85)); ctx.fillEllipse(in: CGRect(x: cx - u*0.35, y: cy - u*0.35, width: u*0.7, height: u*0.7))
    default: // Editorial Ink
        ctx.setFillColor(rgba(250, 248, 244, 1)); ctx.fill(r)
        ctx.setStrokeColor(rgba(24, 24, 27, 0.92)); ctx.setLineWidth(2.6)
        ctx.strokeEllipse(in: CGRect(x: cx - u*0.95, y: cy - u*0.95, width: u*1.9, height: u*1.9))
        ctx.setFillColor(rgba(24, 24, 27, 0.92)); ctx.fillEllipse(in: CGRect(x: cx - u*0.25, y: cy - u*0.25, width: u*0.5, height: u*0.5))
        ctx.move(to: CGPoint(x: cx - u*1.2, y: cy + u*0.8)); ctx.addLine(to: CGPoint(x: cx + u*1.2, y: cy - u*0.8)); ctx.strokePath()
    }
    ctx.restoreGState()
}

func gridRect(_ i: Int) -> CGRect {
    let col = i % 3, row = i / 3
    return CGRect(x: 110 + CGFloat(col)*574, y: 92 + CGFloat(row)*460, width: 544, height: 432)
}
let modalR = CGRect(x: 410, y: 120, width: 1100, height: 840)

// 2 crisp hero-zoom beats: Isometric 2.5D (idx 1) -> Frosted Glass (idx 4)
struct Beat { let idx: Int; let tClick: Double; let tOpen: Double; let tClose: Double; let tEnd: Double }
let beats = [
    Beat(idx: 1, tClick: 0.62, tOpen: 0.98, tClose: 2.00, tEnd: 2.24),
    Beat(idx: 4, tClick: 2.86, tOpen: 3.22, tClose: 4.24, tEnd: 4.48),
]

let ptRest = CGPoint(x: 960, y: 990)
let pt0 = CGPoint(x: gridRect(1).midX, y: gridRect(1).midY)
let pt1 = CGPoint(x: gridRect(4).midX, y: gridRect(4).midY)
let ptX = CGPoint(x: modalR.maxX - 34, y: modalR.minY + 34)

func curPos(_ t: Double) -> CGPoint {
    if t < 0.14 { return ptRest }
    if t < beats[0].tClick { return quad(ptRest, CGPoint(x: 780, y: 620), pt0, easeInOutCubic(prog(t, 0.14, beats[0].tClick - 0.03))) }
    if t < beats[0].tClose { return quad(pt0, CGPoint(x: 1260, y: 380), ptX, easeInOutCubic(prog(t, beats[0].tOpen + 0.08, beats[0].tClose - 0.04))) }
    if t < beats[1].tClick { return quad(ptX, CGPoint(x: 1240, y: 520), pt1, easeInOutCubic(prog(t, beats[0].tClose + 0.10, beats[1].tClick - 0.03))) }
    if t < beats[1].tClose { return quad(pt1, CGPoint(x: 1320, y: 480), ptX, easeInOutCubic(prog(t, beats[1].tOpen + 0.08, beats[1].tClose - 0.04))) }
    return quad(ptX, CGPoint(x: 1240, y: 740), ptRest, easeInOutCubic(prog(t, beats[1].tClose + 0.10, DURATION - 0.08)))
}

func drawCard(_ ctx: CGContext, idx: Int, rect: CGRect, hi: Bool = false) {
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 26, color: rgba(15, 23, 42, hi ? 0.14 : 0.07))
    ctx.addPath(rrect(rect, 22)); ctx.setFillColor(rgba(255, 255, 255, 1)); ctx.fillPath(); ctx.restoreGState()
    ctx.setStrokeColor(hi ? rgba(37, 99, 235, 0.85) : rgba(226, 232, 240, 0.95)); ctx.setLineWidth(hi ? 2.4 : 1.3); ctx.addPath(rrect(rect, 22)); ctx.strokePath()
    drawStyleArt(ctx, idx: idx, in: CGRect(x: rect.minX + 16, y: rect.minY + 16, width: rect.width - 32, height: rect.height - 76))
    drawText(ctx, styleNames[idx], x: rect.midX, cy: rect.maxY - 30, font: makeFont(20, .semibold), color: rgba(15, 23, 42, 1.0))
}

func drawFrame(_ ctx: CGContext, t: Double) {
    let bg = CGGradient(colorsSpace: cs, colors: [rgba(244, 247, 253, 1), rgba(250, 252, 255, 1)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: W, y: H), options: [])

    for i in 0..<6 {
        let isHi = beats.contains { $0.idx == i && t >= $0.tClick - 0.22 && t < $0.tClick + 0.05 }
        drawCard(ctx, idx: i, rect: gridRect(i), hi: isHi)
    }

    for b in beats where t >= b.tClick && t <= b.tEnd {
        let p = t < b.tClose ? easeOutQuart(prog(t, b.tClick, b.tOpen)) : 1.0 - easeOutCubic(prog(t, b.tClose, b.tEnd))
        ctx.setFillColor(rgba(15, 23, 42, CGFloat(0.45 * p))); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let r = lerpRect(gridRect(b.idx), modalR, p)
        ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 52, color: rgba(15, 23, 42, CGFloat(0.24 * p)))
        ctx.addPath(rrect(r, 26)); ctx.setFillColor(rgba(255, 255, 255, 1)); ctx.fillPath(); ctx.restoreGState()
        drawStyleArt(ctx, idx: b.idx, in: CGRect(x: r.minX + 30, y: r.minY + 78, width: r.width - 60, height: r.height - 110))
        if p > 0.3 {
            ctx.saveGState(); ctx.setAlpha(CGFloat(clamp01((p - 0.3)/0.5)))
            drawText(ctx, styleNames[b.idx], x: r.minX + 34, cy: r.minY + 40, font: makeFont(26, .bold), color: rgba(15, 23, 42, 1), center: false)
            let cr = CGRect(x: r.maxX - 52, y: r.minY + 20, width: 36, height: 36)
            ctx.addPath(rrect(cr, 18)); ctx.setFillColor(rgba(241, 245, 249, 1)); ctx.fillPath()
            drawText(ctx, "×", x: cr.midX, cy: cr.midY - 1, font: makeFont(22, .medium), color: rgba(51, 65, 85, 1))
            ctx.restoreGState()
        }
    }

    let cDip = max(max(dip(t, beats[0].tClick), dip(t, beats[0].tClose)), max(dip(t, beats[1].tClick), dip(t, beats[1].tClose)))
    drawCursor(ctx, curPos(t), cDip)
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
print("OK 06_style_lightbox_wall")
