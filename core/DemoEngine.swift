import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import AVFoundation
import AppKit

// ============================================================================
// DemoEngine.swift — Deterministic Native macOS 60fps UI Motion Kernel
// Zero external dependencies. Top-left origin (1920x1080 logical canvas),
// CTFontGetCapHeight optical centering, unified offscreen sheet compositing,
// keyframed CameraRig zoom/follow, procedural 44.1kHz stereo Foley audio,
// monotonic SequentialVideoReader, BeatTimeline assertions, --preview & --verify.
// ============================================================================

public let demoColorSpace = CGColorSpaceCreateDeviceRGB()

// MARK: - Math & Easing
@inline(__always) public func clamp01(_ x: Double) -> Double { min(1.0, max(0.0, x)) }
@inline(__always) public func prog(_ t: Double, _ a: Double, _ b: Double) -> Double {
    b > a ? clamp01((t - a) / (b - a)) : (t >= b ? 1.0 : 0.0)
}
@inline(__always) public func lerp(_ a: Double, _ b: Double, _ p: Double) -> Double { a + (b - a) * p }
@inline(__always) public func lerpCG(_ a: CGFloat, _ b: CGFloat, _ p: Double) -> CGFloat { a + (b - a) * CGFloat(p) }
public func lerpRect(_ a: CGRect, _ b: CGRect, _ p: Double) -> CGRect {
    CGRect(x: lerpCG(a.minX, b.minX, p), y: lerpCG(a.minY, b.minY, p),
           width: lerpCG(a.width, b.width, p), height: lerpCG(a.height, b.height, p))
}
public func easeOutCubic(_ x: Double) -> Double { let t = clamp01(x); return 1.0 - pow(1.0 - t, 3) }
public func easeOutQuart(_ x: Double) -> Double { let t = clamp01(x); return 1.0 - pow(1.0 - t, 4) }
public func easeOutBack(_ x: Double) -> Double {
    let t = clamp01(x), c1 = 1.70158, c3 = c1 + 1.0
    return 1.0 + c3 * pow(t - 1.0, 3) + c1 * pow(t - 1.0, 2)
}
public func easeInCubic(_ x: Double) -> Double { let t = clamp01(x); return t * t * t }
public func easeInOutCubic(_ x: Double) -> Double {
    let t = clamp01(x)
    return t < 0.5 ? 4.0 * t * t * t : 1.0 - pow(-2.0 * t + 2.0, 3) / 2.0
}
public func quadBezier(_ p0: CGPoint, _ c: CGPoint, _ p1: CGPoint, _ t: Double) -> CGPoint {
    let u = CGFloat(1.0 - t), v = CGFloat(t)
    return CGPoint(x: u*u*p0.x + 2*u*v*c.x + v*v*p1.x, y: u*u*p0.y + 2*u*v*c.y + v*v*p1.y)
}
public func clickDip(_ t: Double, _ tc: Double) -> Double {
    let dt = t - tc
    if dt < 0 || dt > 0.20 { return 0 }
    return dt < 0.07 ? easeOutCubic(dt / 0.07) : 1.0 - easeOutCubic((dt - 0.07) / 0.13)
}

// MARK: - Colors & Primitives
public typealias RGBTuple = (CGFloat, CGFloat, CGFloat)

public func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor {
    CGColor(colorSpace: demoColorSpace, components: [r / 255.0, g / 255.0, b / 255.0, a])!
}
public func mixRGB(_ c0: RGBTuple, _ c1: RGBTuple, _ p: Double) -> RGBTuple {
    let f = CGFloat(clamp01(p))
    return (c0.0 + (c1.0 - c0.0) * f, c0.1 + (c1.1 - c0.1) * f, c0.2 + (c1.2 - c0.2) * f)
}
public func mixColor(_ c0: RGBTuple, _ c1: RGBTuple, _ p: Double, alpha: CGFloat = 1.0) -> CGColor {
    let m = mixRGB(c0, c1, p)
    return rgba(m.0, m.1, m.2, alpha)
}
public func makeFont(_ size: CGFloat, _ weight: NSFont.Weight = .regular, mono: Bool = false) -> CTFont {
    if mono { return NSFont.monospacedSystemFont(ofSize: size, weight: weight) as CTFont }
    return NSFont.systemFont(ofSize: size, weight: weight) as CTFont
}
public func rrect(_ r: CGRect, _ rad: CGFloat) -> CGPath {
    let cr = min(rad, min(r.width, r.height) / 2.0)
    return CGPath(roundedRect: r, cornerWidth: cr, cornerHeight: cr, transform: nil)
}
public func fillRR(_ ctx: CGContext, _ r: CGRect, _ rad: CGFloat, _ col: CGColor) {
    ctx.saveGState(); ctx.addPath(rrect(r, rad)); ctx.setFillColor(col); ctx.fillPath(); ctx.restoreGState()
}
public func strokeRR(_ ctx: CGContext, _ r: CGRect, _ rad: CGFloat, _ col: CGColor, _ lw: CGFloat = 1.0) {
    ctx.saveGState(); ctx.addPath(rrect(r, rad)); ctx.setStrokeColor(col); ctx.setLineWidth(lw); ctx.strokePath(); ctx.restoreGState()
}
public func cardRR(_ ctx: CGContext, _ r: CGRect, _ rad: CGFloat, fill: CGColor, border: CGColor? = nil,
                   blur: CGFloat = 24, sy: CGFloat = 10, sa: CGFloat = 0.08) {
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -sy), blur: blur, color: rgba(15, 23, 42, sa))
    ctx.addPath(rrect(r, rad)); ctx.setFillColor(fill); ctx.fillPath()
    ctx.restoreGState()
    if let b = border { strokeRR(ctx, r, rad, b, 1.1) }
}

// MARK: - Relative Asset Image Loader & Aspect-Fill Compositor (Zero Absolute Paths)
public func resolveRepoRelativePath(_ relativePath: String) -> String {
    let fm = FileManager.default
    if fm.fileExists(atPath: relativePath) { return relativePath }
    let execDir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
    for candidate in [
        execDir.appendingPathComponent(relativePath).path,
        execDir.deletingLastPathComponent().appendingPathComponent(relativePath).path
    ] {
        if fm.fileExists(atPath: candidate) { return candidate }
    }
    return relativePath
}

public func loadAssetImage(_ relativePath: String, fallbackTop: RGBTuple = (30, 41, 59), fallbackBot: RGBTuple = (15, 23, 42)) -> CGImage {
    let resolved = resolveRepoRelativePath(relativePath)
    if let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: resolved) as CFURL, nil),
       let img = CGImageSourceCreateImageAtIndex(src, 0, nil) {
        return img
    }
    // Graceful procedural fallback if executed outside repo root without assets/
    let c = CGContext(data: nil, width: 640, height: 360, bitsPerComponent: 8, bytesPerRow: 0,
                      space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let g = CGGradient(colorsSpace: demoColorSpace,
                       colors: [rgba(fallbackTop.0, fallbackTop.1, fallbackTop.2, 1),
                                rgba(fallbackBot.0, fallbackBot.1, fallbackBot.2, 1)] as CFArray,
                       locations: [0, 1])!
    c.drawLinearGradient(g, start: CGPoint(x: 0, y: 360), end: CGPoint(x: 640, y: 0), options: [])
    return c.makeImage()!
}

public func drawAspectFillImage(_ ctx: CGContext, _ img: CGImage, in rect: CGRect, radius: CGFloat = 0,
                                zoom: CGFloat = 1.0, panX: CGFloat = 0, panY: CGFloat = 0, alpha: CGFloat = 1.0) {
    guard alpha > 0.005 else { return }
    let iw = CGFloat(img.width), ih = CGFloat(img.height)
    guard iw > 0 && ih > 0 else { return }
    let scale = max(rect.width / iw, rect.height / ih) * zoom
    let dw = iw * scale, dh = ih * scale
    let dx = rect.midX - dw / 2.0 + panX
    let dy = rect.midY - dh / 2.0 + panY

    ctx.saveGState()
    ctx.setAlpha(alpha)
    if radius > 0 { ctx.addPath(rrect(rect, radius)); ctx.clip() } else { ctx.clip(to: rect) }
    ctx.translateBy(x: dx, y: dy + dh)
    ctx.scaleBy(x: 1, y: -1)
    ctx.interpolationQuality = .high
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: dw, height: dh))
    ctx.restoreGState()
}

// MARK: - Optical Typography (CTFontGetCapHeight)
public func measureTextWidth(_ s: String, _ font: CTFont) -> CGFloat {
    guard !s.isEmpty else { return 0 }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font]))
    return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
}
public func drawOpticalText(_ ctx: CGContext, _ s: String, x: CGFloat, cy: CGFloat,
                            font: CTFont, color: CGColor, align: NSTextAlignment = .left) {
    guard !s.isEmpty else { return }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color]))
    let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    let capH = CTFontGetCapHeight(font)
    let dx = align == .center ? x - w / 2.0 : (align == .right ? x - w : x)
    ctx.saveGState()
    ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: dx, y: cy + capH / 2.0)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

// MARK: - Unified Offscreen Sheet Compositing ("套娃" prevents alpha/shadow bleed)
public func renderOffscreenSheet(_ parent: CGContext, rect: CGRect, alpha: Double, ySlide: CGFloat = 0,
                                 pad: CGFloat = 44, drawBody: (CGContext, CGRect) -> Void) {
    guard alpha > 0.005 else { return }
    let bw = Int(ceil(rect.width + pad * 2)), bh = Int(ceil(rect.height + pad * 2))
    guard let sub = CGContext(data: nil, width: bw, height: bh, bitsPerComponent: 8, bytesPerRow: 0,
                              space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    sub.translateBy(x: 0, y: CGFloat(bh))
    sub.scaleBy(x: 1, y: -1)
    let localRect = CGRect(x: pad, y: pad, width: rect.width, height: rect.height)
    drawBody(sub, localRect)
    guard let img = sub.makeImage() else { return }
    parent.saveGState()
    parent.setAlpha(CGFloat(clamp01(alpha)))
    let dst = CGRect(x: rect.minX - pad, y: rect.minY - pad + ySlide, width: CGFloat(bw), height: CGFloat(bh))
    parent.translateBy(x: dst.minX, y: dst.maxY)
    parent.scaleBy(x: 1, y: -1)
    parent.draw(img, in: CGRect(x: 0, y: 0, width: dst.width, height: dst.height))
    parent.restoreGState()
}

// MARK: - Keyframed CameraRig (Zoom & Pan Follow)
public struct CameraKeyframe {
    public let t: Double; public let cx: CGFloat; public let cy: CGFloat; public let zoom: CGFloat
    public init(t: Double, cx: CGFloat, cy: CGFloat, zoom: CGFloat) {
        self.t = t; self.cx = cx; self.cy = cy; self.zoom = zoom
    }
}
public struct CameraRig {
    public let keyframes: [CameraKeyframe]
    public init(_ keyframes: [CameraKeyframe]) { self.keyframes = keyframes }
    public func state(at t: Double) -> (cx: CGFloat, cy: CGFloat, zoom: CGFloat) {
        guard let first = keyframes.first else { return (960, 540, 1.0) }
        if t <= first.t { return (first.cx, first.cy, first.zoom) }
        for i in 0..<(keyframes.count - 1) {
            let a = keyframes[i], b = keyframes[i + 1]
            if t >= a.t && t <= b.t {
                let p = easeInOutCubic(prog(t, a.t, b.t))
                return (lerpCG(a.cx, b.cx, p), lerpCG(a.cy, b.cy, p), lerpCG(a.zoom, b.zoom, p))
            }
        }
        let last = keyframes.last!
        return (last.cx, last.cy, last.zoom)
    }
    public func apply(_ ctx: CGContext, t: Double, canvasW: CGFloat = 1920, canvasH: CGFloat = 1080) {
        let s = state(at: t)
        ctx.translateBy(x: canvasW / 2.0, y: canvasH / 2.0)
        ctx.scaleBy(x: s.zoom, y: s.zoom)
        ctx.translateBy(x: -s.cx, y: -s.cy)
    }
}

// MARK: - Vector Pointer Cursor & Click Ripple
public func drawCursor(_ ctx: CGContext, at pt: CGPoint, dip: Double = 0, clickTimes: [Double] = [], t: Double = 0, alpha: CGFloat = 1.0) {
    guard alpha > 0.01 else { return }
    ctx.saveGState(); ctx.setAlpha(alpha)
    for tc in clickTimes {
        let dt = t - tc
        if dt >= 0 && dt <= 0.34 {
            let p = easeOutQuart(dt / 0.34)
            let rad = lerpCG(6, 28, p)
            ctx.setStrokeColor(rgba(59, 130, 246, CGFloat(0.45 * (1.0 - p))))
            ctx.setLineWidth(2.0)
            ctx.strokeEllipse(in: CGRect(x: pt.x - rad, y: pt.y - rad, width: rad * 2, height: rad * 2))
        }
    }
    ctx.translateBy(x: pt.x, y: pt.y)
    let sc = CGFloat(1.0 - 0.14 * dip)
    ctx.scaleBy(x: sc, y: sc)
    let p = CGMutablePath()
    p.move(to: .zero); p.addLine(to: CGPoint(x: 0, y: 24)); p.addLine(to: CGPoint(x: 5.8, y: 18.6))
    p.addLine(to: CGPoint(x: 10.6, y: 28)); p.addLine(to: CGPoint(x: 14, y: 26.2))
    p.addLine(to: CGPoint(x: 9.2, y: 16.8)); p.addLine(to: CGPoint(x: 16.8, y: 16.8)); p.closeSubpath()
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 7, color: rgba(0, 0, 0, 0.28))
    ctx.addPath(p); ctx.setFillColor(rgba(15, 23, 42, 1)); ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(p); ctx.setStrokeColor(rgba(255, 255, 255, 1)); ctx.setLineWidth(2.0); ctx.setLineJoin(.round); ctx.strokePath()
    ctx.restoreGState()
}

// MARK: - BeatTimeline Self-Check Assertions (P2 Engineering Guard)
public struct Beat {
    public let name: String; public let start: Double; public let end: Double
    public init(_ name: String, _ start: Double, _ end: Double) { self.name = name; self.start = start; self.end = end }
}
public struct BeatTimeline {
    public let duration: Double; public let fps: Int; public let beats: [Beat]
    public init(duration: Double, fps: Int = 60, beats: [Beat]) {
        self.duration = duration; self.fps = fps; self.beats = beats
    }
    public func validateAndPrint(title: String) {
        let totalFrames = Int(round(duration * Double(fps)))
        print("[\(title)] Timeline: \(String(format: "%.2fs", duration)) @ \(fps)fps (\(totalFrames) frames)")
        for b in beats {
            if b.start < 0 || b.end < b.start || b.end > duration + 0.001 {
                fatalError("[BeatTimeline Assertion Failed] Beat '\(b.name)' (\(b.start)s..\(b.end)s) exceeds [0, \(duration)s]!")
            }
            print(String(format: "  • %-26s %5.2fs -> %5.2fs  (frames %3d..%3d)",
                         (b.name as NSString).utf8String!, b.start, b.end,
                         Int(round(b.start * Double(fps))), Int(round(b.end * Double(fps)))))
        }
    }
}

// Bridge asynchronous AVFoundation reads to the synchronous CLI examples.
// The worker never uses the main actor. Do not call this from a UI render loop.
private func readMedia<T>(_ body: @escaping () async throws -> T) -> T {
    let done = DispatchSemaphore(value: 0)
    var result: Result<T, Error>?
    Task.detached {
        do { result = .success(try await body()) }
        catch { result = .failure(error) }
        done.signal()
    }
    guard done.wait(timeout: .now() + 60) == .success, let value = result else {
        fatalError("AVFoundation read timed out")
    }
    do { return try value.get() }
    catch { fatalError("AVFoundation read failed: \(error)") }
}

private func writeFoley(_ samples: [Float], to url: URL) throws {
    var data = Data()
    func text(_ word: String) { data.append(contentsOf: word.utf8) }
    func put<T: FixedWidthInteger>(_ value: T) {
        withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }
    let bytes = UInt32(samples.count * 2)
    text("RIFF"); put(bytes + 36); text("WAVEfmt "); put(UInt32(16))
    put(UInt16(1)); put(UInt16(2)); put(UInt32(44100)); put(UInt32(44100 * 4))
    put(UInt16(4)); put(UInt16(16)); text("data"); put(bytes)
    for sample in samples { put(Int16((max(-1, min(1, sample)) * 32767).rounded())) }
    try data.write(to: url, options: .atomic)
}

// MARK: - Monotonic SequentialVideoReader (Zero Frozen Frames)
public final class SequentialVideoReader {
    private let reader: AVAssetReader
    private let output: AVAssetReaderTrackOutput
    private var lastImage: CGImage?
    private var lastPTS: Double = -1.0
    private let ciCtx = CIContext(options: [.useSoftwareRenderer: false])

    public init(path: String) {
        let url = URL(fileURLWithPath: path)
        let asset = AVURLAsset(url: url)
        guard let track = readMedia({ try await asset.loadTracks(withMediaType: .video).first }) else {
            fatalError("[SequentialVideoReader] Missing video track at \(path)")
        }
        guard let r = try? AVAssetReader(asset: asset) else {
            fatalError("[SequentialVideoReader] AVAssetReader init failed for \(path) (check macOS sandbox / VideoToolbox)")
        }
        let out = AVAssetReaderTrackOutput(track: track, outputSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ])
        r.add(out)
        guard r.startReading() else {
            fatalError("[SequentialVideoReader] startReading() failed: \(String(describing: r.error))")
        }
        self.reader = r; self.output = out
    }

    public func frame(at targetSeconds: Double) -> CGImage {
        if targetSeconds < lastPTS - 0.0001 {
            fatalError("[SequentialVideoReader] Non-monotonic seek (\(targetSeconds) < \(lastPTS)); instantiate a new reader per segment.")
        }
        while lastPTS < targetSeconds {
            guard let sb = output.copyNextSampleBuffer(), let pb = CMSampleBufferGetImageBuffer(sb) else { break }
            let pts = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sb))
            let ci = CIImage(cvPixelBuffer: pb)
            if let cg = ciCtx.createCGImage(ci, from: ci.extent) {
                lastImage = cg; lastPTS = pts
            }
        }
        guard let img = lastImage else {
            fatalError("[SequentialVideoReader] Decoded 0 frames before \(targetSeconds)s")
        }
        return img
    }
}

// MARK: - Procedural 44.1kHz Stereo Foley Audio Synthesizer
public enum FoleyEvent {
    case click(Double, pan: Double = 0.0)
    case softTick(Double)
    case whoosh(Double, duration: Double = 0.28)
}

public func makeFoleyBuffer(duration: Double, events: [FoleyEvent], sampleRate: Double = 44100.0) -> [Float] {
    let n = Int(ceil(duration * sampleRate))
    var pcm = [Float](repeating: 0, count: n * 2) // interleaved L, R
    for ev in events {
        switch ev {
        case .click(let t0, let pan):
            let s0 = max(0, Int(t0 * sampleRate)), len = Int(0.022 * sampleRate)
            let gL = Float(sqrt(0.5 * (1.0 - pan))) * 0.22, gR = Float(sqrt(0.5 * (1.0 + pan))) * 0.22
            for i in 0..<len where s0 + i < n {
                let dt = Double(i) / sampleRate
                let env = exp(-dt * 240.0)
                let wave = Float((sin(2.0 * .pi * 1650.0 * dt) * 0.65 + sin(2.0 * .pi * 3100.0 * dt) * 0.35) * env)
                pcm[(s0 + i) * 2] += wave * gL
                pcm[(s0 + i) * 2 + 1] += wave * gR
            }
        case .softTick(let t0):
            let s0 = max(0, Int(t0 * sampleRate)), len = Int(0.012 * sampleRate)
            for i in 0..<len where s0 + i < n {
                let dt = Double(i) / sampleRate
                let wave = Float(sin(2.0 * .pi * 2200.0 * dt) * exp(-dt * 380.0)) * 0.08
                pcm[(s0 + i) * 2] += wave; pcm[(s0 + i) * 2 + 1] += wave
            }
        case .whoosh(let t0, let dur):
            let s0 = max(0, Int(t0 * sampleRate)), len = Int(dur * sampleRate)
            var seed: UInt64 = 0x9E3779B97F4A7C15
            var lp: Double = 0
            for i in 0..<len where s0 + i < n {
                let u = Double(i) / Double(max(1, len))
                let env = sin(.pi * u) * sin(.pi * u) * 0.075
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let white = Double(Int64(bitPattern: seed >> 33) - (1 << 30)) / Double(1 << 30)
                lp = lp * 0.86 + white * 0.14
                let v = Float(lp * env)
                pcm[(s0 + i) * 2] += v; pcm[(s0 + i) * 2 + 1] += v
            }
        }
    }
    return pcm
}

// MARK: - Native Gate 2 Post-Encode MP4 Verifier (--verify, zero ffmpeg required!)
public func verifyEncodedMP4(mp4Path: String, gridOutPath: String? = nil, expectAudio: Bool = false) {
    let url = URL(fileURLWithPath: mp4Path)
    guard let attrs = try? FileManager.default.attributesOfItem(atPath: mp4Path),
          let fileSize = attrs[.size] as? Int, fileSize > 4096 else {
        fatalError("[Gate 2 Verify Failed] File missing or empty: \(mp4Path)")
    }
    let asset = AVURLAsset(url: url)
    guard let vTrack = readMedia({ try await asset.loadTracks(withMediaType: .video).first }) else {
        fatalError("[Gate 2 Verify Failed] No video track found in \(mp4Path)")
    }
    let (natural, transform, rate, range) = readMedia {
        try await vTrack.load(.naturalSize, .preferredTransform, .nominalFrameRate, .timeRange)
    }
    let size = natural.applying(transform)
    let w = Int(abs(round(size.width))), h = Int(abs(round(size.height)))
    let fps = Double(rate), dur = range.duration.seconds
    if expectAudio {
        guard let audio = readMedia({ try await asset.loadTracks(withMediaType: .audio).first }) else {
            fatalError("[Gate 2 Verify Failed] Missing expected audio track")
        }
        let sound = readMedia { try await audio.load(.timeRange) }
        guard abs(sound.start.seconds - range.start.seconds) <= 0.15,
              abs(sound.duration.seconds - dur) <= 0.15,
              abs(sound.end.seconds - range.end.seconds) <= 0.15 else {
            fatalError("[Gate 2 Verify Failed] Audio and video timings differ by more than 150 ms")
        }
    }
    guard w >= 640 && h >= 360 && dur > 0.5 && fps >= 24.0 else {
        fatalError("[Gate 2 Verify Failed] Unexpected stream geometry \(w)x\(h) @ \(fps)fps, dur=\(dur)s")
    }

    let gen = AVAssetImageGenerator(asset: asset)
    gen.appliesPreferredTrackTransform = true
    gen.requestedTimeToleranceBefore = .zero
    gen.requestedTimeToleranceAfter = .zero

    let cols = 4, rows = 2, count = cols * rows
    let thumbW = 480, thumbH = Int(round(Double(thumbW) * Double(h) / Double(w)))
    let sheet = CGContext(data: nil, width: cols * thumbW, height: rows * thumbH, bitsPerComponent: 8, bytesPerRow: 0,
                          space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

    for i in 0..<count {
        let ts = min(max(0.02, dur * (Double(i) + 0.35) / Double(count)), dur - 0.05)
        let cm = CMTime(seconds: ts, preferredTimescale: 600)
        guard let cg = readMedia({ try? await gen.image(at: cm).image }) else {
            fatalError("[Gate 2 Verify Failed] Could not decode frame at \(String(format: "%.2fs", ts)) from \(mp4Path)")
        }
        // Sample center pixel block to guard against all-black frames
        let probe = CGContext(data: nil, width: 16, height: 16, bitsPerComponent: 8, bytesPerRow: 64,
                              space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        probe.draw(cg, in: CGRect(x: 0, y: 0, width: 16, height: 16))
        let ptr = probe.data!.assumingMemoryBound(to: UInt8.self)
        var maxLuma: Int = 0
        for p in 0..<(16 * 16) {
            let l = Int(ptr[p * 4]) + Int(ptr[p * 4 + 1]) + Int(ptr[p * 4 + 2])
            if l > maxLuma { maxLuma = l }
        }
        if maxLuma < 8 {
            fatalError("[Gate 2 Verify Failed] Decoded black frame at \(String(format: "%.2fs", ts))!")
        }
        let c = i % cols, r = (rows - 1) - (i / cols)
        sheet.draw(cg, in: CGRect(x: c * thumbW, y: r * thumbH, width: thumbW, height: thumbH))
    }

    let outGrid = gridOutPath ?? mp4Path.replacingOccurrences(of: ".mp4", with: "_verify_grid.png")
    if let gridImg = sheet.makeImage(),
       let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outGrid) as CFURL, UTType.png.identifier as CFString, 1, nil) {
        CGImageDestinationAddImage(dest, gridImg, nil)
        CGImageDestinationFinalize(dest)
    }
    print(String(format: "[Gate 2 Verified OK] %@ — %dx%d @ %.1ffps · %.2fs · %.1f KB -> %@",
                 (mp4Path as NSString).lastPathComponent, w, h, fps, dur, Double(fileSize) / 1024.0, outGrid))
}

// MARK: - Unified DemoRenderer Runner
public enum DemoRenderer {
    public static func run(
        title: String,
        timeline: BeatTimeline,
        outMP4: String,
        outGIF: String? = nil,
        foleyEvents: [FoleyEvent] = [],
        drawFrame: (_ ctx: CGContext, _ t: Double) -> Void
    ) {
        let args = CommandLine.arguments
        if let vIdx = args.firstIndex(of: "--verify") {
            let target = (vIdx + 1 < args.count) ? args[vIdx + 1] : outMP4
            verifyEncodedMP4(mp4Path: target, expectAudio: !foleyEvents.isEmpty)
            return
        }

        timeline.validateAndPrint(title: title)
        let is720 = args.contains("--720p")
        let isPreview = args.contains("--preview")
        let isPNGSeq = args.contains("--png-seq")

        let outW = is720 ? 1280 : 1920
        let outH = is720 ? 720 : 1080
        let scaleFactor = CGFloat(outW) / 1920.0
        let fps = timeline.fps
        let totalFrames = Int(round(timeline.duration * Double(fps)))

        try? FileManager.default.createDirectory(at: URL(fileURLWithPath: outMP4).deletingLastPathComponent(), withIntermediateDirectories: true)
        if let g = outGIF {
            try? FileManager.default.createDirectory(at: URL(fileURLWithPath: g).deletingLastPathComponent(), withIntermediateDirectories: true)
        }

        // Gate 1: Fast 8-frame contact sheet preview (< 1 second)
        if isPreview {
            let cols = 4, rows = 2, tw = 480, th = 270
            let sheet = CGContext(data: nil, width: cols * tw, height: rows * th, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            for i in 0..<(cols * rows) {
                let t = timeline.duration * (Double(i) + 0.35) / Double(cols * rows)
                let fc = CGContext(data: nil, width: tw, height: th, bitsPerComponent: 8, bytesPerRow: 0,
                                   space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                fc.translateBy(x: 0, y: CGFloat(th)); fc.scaleBy(x: CGFloat(tw) / 1920.0, y: -CGFloat(th) / 1080.0)
                drawFrame(fc, t)
                if let img = fc.makeImage() {
                    let c = i % cols, r = (rows - 1) - (i / cols)
                    sheet.draw(img, in: CGRect(x: c * tw, y: r * th, width: tw, height: th))
                }
            }
            let previewPath = outMP4.replacingOccurrences(of: ".mp4", with: "_contact_sheet.png")
            if let img = sheet.makeImage(),
               let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: previewPath) as CFURL, UTType.png.identifier as CFString, 1, nil) {
                CGImageDestinationAddImage(dest, img, nil); CGImageDestinationFinalize(dest)
            }
            print("[Gate 1 Preview OK] \(previewPath)")
            return
        }

        let gw = 640, gh = 360, gifStep = 3
        var gifDestOpt: CGImageDestination? = nil
        let gifProps = [kCGImagePropertyGIFDictionary: [
            kCGImagePropertyGIFDelayTime: Double(gifStep) / Double(fps),
            kCGImagePropertyGIFUnclampedDelayTime: Double(gifStep) / Double(fps)
        ]] as CFDictionary
        if let gPath = outGIF {
            let gd = CGImageDestinationCreateWithURL(URL(fileURLWithPath: gPath) as CFURL, UTType.gif.identifier as CFString, (totalFrames + gifStep - 1) / gifStep, nil)!
            CGImageDestinationSetProperties(gd, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
            gifDestOpt = gd
        }

        func addGIFFrame(_ ctx: CGContext, _ f: Int) {
            if let gd = gifDestOpt, f % gifStep == 0, let fullImg = ctx.makeImage() {
                let gctx = CGContext(data: nil, width: gw, height: gh, bitsPerComponent: 8, bytesPerRow: 0,
                                     space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                gctx.interpolationQuality = .high
                gctx.draw(fullImg, in: CGRect(x: 0, y: 0, width: gw, height: gh))
                if let gImg = gctx.makeImage() { CGImageDestinationAddImage(gd, gImg, gifProps) }
            }
        }

        // Sandbox PNG-sequence fallback (--png-seq)
        if isPNGSeq {
            let seqDir = outMP4.replacingOccurrences(of: ".mp4", with: "_frames")
            try? FileManager.default.createDirectory(atPath: seqDir, withIntermediateDirectories: true)
            for f in 0..<totalFrames {
                autoreleasepool {
                    let fc = CGContext(data: nil, width: outW, height: outH, bitsPerComponent: 8, bytesPerRow: 0,
                                       space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                    fc.translateBy(x: 0, y: CGFloat(outH)); fc.scaleBy(x: scaleFactor, y: -scaleFactor)
                    drawFrame(fc, Double(f) / Double(fps))
                    addGIFFrame(fc, f)
                    let p = String(format: "%@/frame_%04d.png", seqDir, f)
                    if let img = fc.makeImage(),
                       let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: p) as CFURL, UTType.png.identifier as CFString, 1, nil) {
                        CGImageDestinationAddImage(d, img, nil)
                        guard CGImageDestinationFinalize(d) else { fatalError("Cannot write PNG frame") }
                    } else { fatalError("Cannot create PNG frame") }
                }
            }
            if let gd = gifDestOpt, !CGImageDestinationFinalize(gd) { fatalError("GIF write failed") }
            func quote(_ path: String) -> String { "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'" }
            // Limit the input so stale frames from a previous, longer run cannot leak in.
            let duration = Double(totalFrames) / Double(fps)
            var command = "ffmpeg -framerate \(fps) -t \(duration) -i \(quote(seqDir + "/frame_%04d.png"))"
            if !foleyEvents.isEmpty {
                let wav = URL(fileURLWithPath: outMP4).deletingPathExtension().path + "_foley.wav"
                do {
                    try writeFoley(makeFoleyBuffer(duration: duration, events: foleyEvents), to: URL(fileURLWithPath: wav))
                } catch { fatalError("Cannot export Foley: \(error)") }
                command += " -i \(quote(wav)) -c:a aac"
            } else { print("[Silent] No Foley events requested.") }
            print("[PNG Sequence OK] \(totalFrames) frames written to \(seqDir)")
            print(command + " -c:v libx264 -pix_fmt yuv420p \(quote(outMP4))")
            return
        }

        // Primary Hardware H.264 MP4 + Optional Audio + Optional GIF
        let mp4URL = URL(fileURLWithPath: outMP4)
        try? FileManager.default.removeItem(at: mp4URL)
        guard let writer = try? AVAssetWriter(outputURL: mp4URL, fileType: .mp4) else {
            fatalError("[DemoRenderer] AVAssetWriter init failed. If running inside a strict sandbox (-11834/-11821), retry binary outside sandbox or pass --png-seq.")
        }
        let vInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: outW, AVVideoHeightKey: outH,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: is720 ? 12_000_000 : 22_000_000,
                AVVideoMaxKeyFrameIntervalKey: fps * 2,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: vInput, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: outW, kCVPixelBufferHeightKey as String: outH
        ])
        writer.add(vInput)

        var aInputOpt: AVAssetWriterInput? = nil
        if !foleyEvents.isEmpty {
            let ai = AVAssetWriterInput(mediaType: .audio, outputSettings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 2,
                AVEncoderBitRateKey: 192_000
            ])
            guard writer.canAdd(ai) else { fatalError("Audio input unavailable. Use --png-seq for WAV.") }
            writer.add(ai); aInputOpt = ai
        }

        guard writer.startWriting() else {
            fatalError("[DemoRenderer] startWriting() failed (\(String(describing: writer.error))). On macOS sandbox VideoToolbox error -11834/-11821: re-run compiled binary unsandboxed or pass --png-seq.")
        }
        writer.startSession(atSourceTime: .zero)
        guard let pool = adaptor.pixelBufferPool else {
            fatalError("[DemoRenderer] pixelBufferPool nil (VideoToolbox blocked by sandbox; retry unsandboxed or pass --png-seq).")
        }

        // Feed procedural stereo audio concurrently in 4096-frame packets so AVAssetWriter interleaver never deadlocks!
        let audioDone = DispatchSemaphore(value: 0)
        if let ai = aInputOpt {
            let pcm = makeFoleyBuffer(duration: timeline.duration, events: foleyEvents)
            let totalAudioFrames = pcm.count / 2
            var asbd = AudioStreamBasicDescription(
                mSampleRate: 44100, mFormatID: kAudioFormatLinearPCM,
                mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
                mBytesPerPacket: 8, mFramesPerPacket: 1, mBytesPerFrame: 8,
                mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0
            )
            var fmtOpt: CMAudioFormatDescription?
            CMAudioFormatDescriptionCreate(allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &fmtOpt)
            let fmt = fmtOpt!
            var cursorFrame = 0
            let chunkFrames = 4096
            let aQueue = DispatchQueue(label: "demo.foley.audio")
            ai.requestMediaDataWhenReady(on: aQueue) {
                while ai.isReadyForMoreMediaData {
                    if cursorFrame >= totalAudioFrames {
                        ai.markAsFinished()
                        audioDone.signal()
                        return
                    }
                    let count = min(chunkFrames, totalAudioFrames - cursorFrame)
                    let byteLen = count * 2 * MemoryLayout<Float>.size
                    var block: CMBlockBuffer?
                    CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: byteLen, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: byteLen, flags: 0, blockBufferOut: &block)
                    pcm.withUnsafeBufferPointer { ptr in
                        let base = UnsafeRawPointer(ptr.baseAddress!.advanced(by: cursorFrame * 2))
                        _ = CMBlockBufferReplaceDataBytes(with: base, blockBuffer: block!, offsetIntoDestination: 0, dataLength: byteLen)
                    }
                    var sb: CMSampleBuffer?
                    let pts = CMTime(value: Int64(cursorFrame), timescale: 44100)
                    CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: block!, formatDescription: fmt, sampleCount: count, presentationTimeStamp: pts, packetDescriptions: nil, sampleBufferOut: &sb)
                    guard let s = sb, ai.append(s) else { fatalError("Audio write failed") }
                    cursorFrame += count
                }
            }
        } else {
            audioDone.signal()
        }

        for f in 0..<totalFrames {
            autoreleasepool {
                while !vInput.isReadyForMoreMediaData {
                    guard writer.status == .writing else { fatalError("Video writer stopped: \(String(describing: writer.error))") }
                    Thread.sleep(forTimeInterval: 0.002)
                }
                var pbOpt: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pbOpt)
                guard let pb = pbOpt else { fatalError("No pixel buffer") }
                CVPixelBufferLockBaseAddress(pb, [])
                let ctx = CGContext(data: CVPixelBufferGetBaseAddress(pb)!, width: outW, height: outH, bitsPerComponent: 8,
                                    bytesPerRow: CVPixelBufferGetBytesPerRow(pb), space: demoColorSpace,
                                    bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)!
                ctx.translateBy(x: 0, y: CGFloat(outH))
                ctx.scaleBy(x: scaleFactor, y: -scaleFactor)
                drawFrame(ctx, Double(f) / Double(fps))

                addGIFFrame(ctx, f)
                CVPixelBufferUnlockBaseAddress(pb, [])
                guard adaptor.append(pb, withPresentationTime: CMTime(value: Int64(f), timescale: Int32(fps))) else { fatalError("Frame write failed") }
            }
        }
        vInput.markAsFinished()
        audioDone.wait()

        let sem = DispatchSemaphore(value: 0)
        writer.finishWriting { sem.signal() }
        sem.wait()
        if writer.status != .completed {
            fatalError("[DemoRenderer] finishWriting failed: \(String(describing: writer.error))")
        }
        if let gd = gifDestOpt, !CGImageDestinationFinalize(gd) { fatalError("GIF write failed") }
        print("[Render Complete] \(outMP4)")
    }
}
