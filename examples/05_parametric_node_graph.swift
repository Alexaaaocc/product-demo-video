import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import AVFoundation
import AppKit

// ============================================================================
// Portfolio 05 — Parametric Node Canvas (Blueprint Interactive Diagram Editor)
// Global theme palette switch + 60fps node drag with live auto-routed Bezier
// connectors + smart alignment snap guide + live (X, Y) HUD (5.00s Loop)
// ============================================================================

let W = 1920, H = 1080, FPS = 60
let DURATION: Double = 5.00
let TOTAL_FRAMES = Int(round(DURATION * Double(FPS)))

let baseDir = "/Users/f/.gemini/antigravity/scratch/portfolio-showcase"
let outMP4  = "\(baseDir)/output/05_parametric_nodes.mp4"
let outGIF  = "\(baseDir)/web/05_parametric_nodes.gif"
let cs = CGColorSpaceCreateDeviceRGB()

@inline(__always) func clamp01(_ x: Double) -> Double { min(1.0, max(0.0, x)) }
@inline(__always) func prog(_ t: Double, _ a: Double, _ b: Double) -> Double { b > a ? clamp01((t - a) / (b - a)) : (t >= b ? 1 : 0) }
@inline(__always) func lerpCG(_ a: CGFloat, _ b: CGFloat, _ p: Double) -> CGFloat { a + (b - a) * CGFloat(p) }
func easeOutCubic(_ x: Double) -> Double { let t = clamp01(x); return 1 - pow(1 - t, 3) }
func easeInOutCubic(_ x: Double) -> Double { let t = clamp01(x); return t < 0.5 ? 4*t*t*t : 1 - pow(-2*t + 2, 3)/2 }
func quad(_ p0: CGPoint, _ c: CGPoint, _ p1: CGPoint, _ t: Double) -> CGPoint { let u = CGFloat(1-t), v = CGFloat(t); return CGPoint(x: u*u*p0.x + 2*u*v*c.x + v*v*p1.x, y: u*u*p0.y + 2*u*v*c.y + v*v*p1.y) }
func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor { CGColor(colorSpace: cs, components: [r/255, g/255, b/255, a])! }
func mix(_ c0: (CGFloat,CGFloat,CGFloat), _ c1: (CGFloat,CGFloat,CGFloat), _ p: Double, a: CGFloat = 1.0) -> CGColor { let f = CGFloat(clamp01(p)); return rgba(c0.0+(c1.0-c0.0)*f, c0.1+(c1.1-c0.1)*f, c0.2+(c1.2-c0.2)*f, a) }
func makeFont(_ s: CGFloat, _ w: NSFont.Weight = .regular) -> CTFont { NSFont.systemFont(ofSize: s, weight: w) as CTFont }
func rrect(_ r: CGRect, _ rad: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: min(rad, r.width/2), cornerHeight: min(rad, r.height/2), transform: nil) }
func drawText(_ ctx: CGContext, _ s: String, x: CGFloat, cy: CGFloat, font: CTFont, color: CGColor, center: Bool = true) {
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color]))
    let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)), capH = CTFontGetCapHeight(font)
    ctx.saveGState(); ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: center ? x - w/2 : x, y: cy + capH/2); CTLineDraw(line, ctx); ctx.restoreGState()
}
func drawCursor(_ ctx: CGContext, _ pt: CGPoint, _ press: Double) {
    ctx.saveGState(); ctx.translateBy(x: pt.x, y: pt.y); let sc = CGFloat(1 - 0.14*press); ctx.scaleBy(x: sc, y: sc)
    let p = CGMutablePath(); p.move(to: .zero); p.addLine(to: CGPoint(x:0,y:24)); p.addLine(to: CGPoint(x:5.8,y:18.6)); p.addLine(to: CGPoint(x:10.6,y:28)); p.addLine(to: CGPoint(x:14,y:26.2)); p.addLine(to: CGPoint(x:9.2,y:16.8)); p.addLine(to: CGPoint(x:16.8,y:16.8)); p.closeSubpath()
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width:0,height:-3), blur:7, color:rgba(0,0,0,0.25)); ctx.addPath(p); ctx.setFillColor(rgba(15,23,42,1)); ctx.fillPath(); ctx.restoreGState()
    ctx.addPath(p); ctx.setStrokeColor(rgba(255,255,255,1)); ctx.setLineWidth(2); ctx.setLineJoin(.round); ctx.strokePath(); ctx.restoreGState()
}

func drawConnector(_ ctx: CGContext, from a: CGPoint, to b: CGPoint, color: CGColor) {
    ctx.saveGState(); ctx.setStrokeColor(color); ctx.setLineWidth(3.0); ctx.setLineCap(.round)
    let midX = (a.x + b.x) * 0.5
    ctx.move(to: a)
    ctx.addCurve(to: b, control1: CGPoint(x: midX, y: a.y), control2: CGPoint(x: midX, y: b.y))
    ctx.strokePath()
    // Arrowhead
    ctx.setFillColor(color)
    let arr = CGMutablePath()
    arr.move(to: b); arr.addLine(to: CGPoint(x: b.x - 12, y: b.y - 6)); arr.addLine(to: CGPoint(x: b.x - 12, y: b.y + 6)); arr.closeSubpath()
    ctx.addPath(arr); ctx.fillPath(); ctx.restoreGState()
}

let themePill1 = CGRect(x: 960 - 154, y: 74, width: 146, height: 42)
let themePill2 = CGRect(x: 960 + 8,   y: 74, width: 146, height: 42)

func drawFrame(_ ctx: CGContext, t: Double) {
    // Blueprint dot-grid canvas
    ctx.setFillColor(rgba(248, 250, 252, 1.0)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
    ctx.setFillColor(rgba(203, 213, 225, 0.55))
    for gx in stride(from: 24, to: W, by: 36) {
        for gy in stride(from: 24, to: H, by: 36) {
            ctx.fillEllipse(in: CGRect(x: gx - 1, y: gy - 1, width: 2, height: 2))
        }
    }

    // Theme morph: Slate Blue -> Emerald Teal -> back to Slate Blue at loop end!
    let themeP = t < 3.80 ? easeInOutCubic(prog(t, 0.65, 1.05)) : 1.0 - easeInOutCubic(prog(t, 4.15, 4.70))
    // Node drag: Process node moves from y=420 -> y=560 (snaps cleanly to alignment!) -> returns smoothly
    let dragP = t < 3.50 ? easeInOutCubic(prog(t, 1.60, 2.55)) : 1.0 - easeInOutCubic(prog(t, 3.80, 4.65))

    // Top Floating Theme Switcher Toolbar
    let tbR = CGRect(x: 960 - 170, y: 64, width: 340, height: 62)
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 22, color: rgba(15, 23, 42, 0.08))
    ctx.addPath(rrect(tbR, 18)); ctx.setFillColor(rgba(255, 255, 255, 1.0)); ctx.fillPath(); ctx.restoreGState()
    ctx.setStrokeColor(rgba(226, 232, 240, 0.9)); ctx.setLineWidth(1.2); ctx.addPath(rrect(tbR, 18)); ctx.strokePath()

    let actPill = CGRect(x: lerpCG(themePill1.minX, themePill2.minX, themeP), y: 74, width: 146, height: 42)
    ctx.addPath(rrect(actPill, 12)); ctx.setFillColor(mix((239,246,255), (236,253,245), themeP)); ctx.fillPath()
    drawText(ctx, "●  Ocean Blue", x: themePill1.midX, cy: themePill1.midY, font: makeFont(14.5, .semibold), color: rgba(37, 99, 235, 1.0))
    drawText(ctx, "●  Emerald",    x: themePill2.midX, cy: themePill2.midY, font: makeFont(14.5, .semibold), color: rgba(5, 150, 105, 1.0))

    // 4 Nodes (Node 1 "Process" moves live at 60fps!)
    let n0 = CGRect(x: 240, y: 500, width: 260, height: 120)
    let n1Y = lerpCG(390, 500, dragP) // snaps horizontally to align with n0 & n3 at y=500!
    let n1 = CGRect(x: 680, y: n1Y, width: 280, height: 120)
    let n2 = CGRect(x: 1140, y: 360, width: 260, height: 120)
    let n3 = CGRect(x: 1140, y: 640, width: 260, height: 120)
    let n4 = CGRect(x: 1520, y: 500, width: 200, height: 120)

    // Smart Red Alignment Snap Guide when n1 aligns with n0/n4 at y=500!
    if abs(n1.midY - n0.midY) < 4.0 && dragP > 0.5 {
        ctx.saveGState(); ctx.setStrokeColor(rgba(239, 68, 68, 0.78)); ctx.setLineWidth(1.5); ctx.setLineDash(phase: 0, lengths: [6, 4])
        ctx.move(to: CGPoint(x: 160, y: n0.midY)); ctx.addLine(to: CGPoint(x: 1760, y: n0.midY)); ctx.strokePath(); ctx.restoreGState()
    }

    // Live Auto-Routed Bezier Connectors
    let lineCol = mix((100,116,139), (16,185,129), themeP)
    drawConnector(ctx, from: CGPoint(x: n0.maxX, y: n0.midY), to: CGPoint(x: n1.minX, y: n1.midY), color: lineCol)
    drawConnector(ctx, from: CGPoint(x: n1.maxX, y: n1.midY), to: CGPoint(x: n2.minX, y: n2.midY), color: lineCol)
    drawConnector(ctx, from: CGPoint(x: n1.maxX, y: n1.midY), to: CGPoint(x: n3.minX, y: n3.midY), color: lineCol)
    drawConnector(ctx, from: CGPoint(x: n2.maxX, y: n2.midY), to: CGPoint(x: n4.minX, y: n4.midY), color: lineCol)
    drawConnector(ctx, from: CGPoint(x: n3.maxX, y: n3.midY), to: CGPoint(x: n4.minX, y: n4.midY), color: lineCol)

    // Draw Nodes
    let nodes: [(CGRect, String, String, Bool)] = [
        (n0, "01 · Source", "Raw Data Stream", false),
        (n1, "02 · Process", "Vector Transform", true),
        (n2, "03A · Render", "60fps CoreGraphics", false),
        (n3, "03B · Audit", "Visual Gate Check", false),
        (n4, "04 · Export", "MP4 + GIF", false),
    ]
    let accent = mix((37,99,235), (5,150,105), themeP)
    let tintBg = mix((239,246,255), (236,253,245), themeP)

    for (r, tag, title, isDragged) in nodes {
        let activeDrag = isDragged && t >= 1.55 && t <= 3.10
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: activeDrag ? -16 : -8), blur: activeDrag ? 30 : 18, color: rgba(15, 23, 42, activeDrag ? 0.14 : 0.07))
        ctx.addPath(rrect(r, 18)); ctx.setFillColor(rgba(255, 255, 255, 1.0)); ctx.fillPath(); ctx.restoreGState()
        ctx.setStrokeColor(activeDrag ? accent : rgba(203, 213, 225, 0.95)); ctx.setLineWidth(activeDrag ? 2.4 : 1.4); ctx.addPath(rrect(r, 18)); ctx.strokePath()
        // Top tag pill
        let pr = CGRect(x: r.minX + 18, y: r.minY + 18, width: 124, height: 26)
        ctx.addPath(rrect(pr, 8)); ctx.setFillColor(tintBg); ctx.fillPath()
        drawText(ctx, tag, x: pr.midX, cy: pr.midY, font: makeFont(12.5, .semibold), color: accent)
        drawText(ctx, title, x: r.minX + 20, cy: r.maxY - 36, font: makeFont(18, .semibold), color: rgba(15, 23, 42, 1.0), center: false)
    }

    // Live Coordinate HUD below dragged node
    if t >= 1.55 && t <= 3.15 {
        let hudR = CGRect(x: n1.midX - 88, y: n1.maxY + 14, width: 176, height: 34)
        ctx.addPath(rrect(hudR, 10)); ctx.setFillColor(rgba(15, 23, 42, 0.92)); ctx.fillPath()
        drawText(ctx, "X: \(Int(n1.minX))   Y: \(Int(n1.minY))", x: hudR.midX, cy: hudR.midY, font: makeFont(13.5, .semibold), color: rgba(255, 255, 255, 1.0))
    }

    // Cursor choreography
    let ptStart = CGPoint(x: 960, y: 240)
    let ptTheme = CGPoint(x: themePill2.midX, y: themePill2.midY)
    let ptN1Start = CGPoint(x: n1.midX, y: 390 + 60)
    let ptN1Cur   = CGPoint(x: n1.midX, y: n1.midY)
    let cPos: CGPoint
    if t < 0.65 { cPos = quad(ptStart, CGPoint(x: 1080, y: 180), ptTheme, easeInOutCubic(prog(t, 0.12, 0.62))) }
    else if t < 1.60 { cPos = quad(ptTheme, CGPoint(x: 980, y: 260), ptN1Start, easeInOutCubic(prog(t, 0.90, 1.56))) }
    else if t < 3.10 { cPos = ptN1Cur }
    else { cPos = quad(ptN1Cur, CGPoint(x: 900, y: 340), ptStart, easeInOutCubic(prog(t, 3.10, 4.65))) }

    let pressing = (t >= 1.60 && t <= 2.60) ? 0.85 : 0.0
    drawCursor(ctx, cPos, pressing)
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
print("OK 05_parametric_nodes")
