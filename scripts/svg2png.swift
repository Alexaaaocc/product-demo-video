#!/usr/bin/env swift
import Foundation
import AppKit
import ImageIO
import UniformTypeIdentifiers

// ============================================================================
// svg2png.swift — Aspect-Preserving Native macOS Retina SVG Rasterizer
// Usage: swift scripts/svg2png.swift input.svg output.png [--scale 4.0]
// Replaces `qlmanage -t` (which crops wide SVGs into 1:1 square thumbnails).
// ============================================================================

let args = CommandLine.arguments
guard args.count >= 3 else {
    fputs("Usage: swift scripts/svg2png.swift <input.svg> <output.png> [--scale 4.0]\n", stderr)
    exit(1)
}
let inPath = args[1], outPath = args[2]
var scale: CGFloat = 4.0
if let idx = args.firstIndex(of: "--scale"), idx + 1 < args.count, let s = Double(args[idx + 1]) {
    scale = CGFloat(max(0.5, s))
}

guard let img = NSImage(contentsOfFile: inPath), img.size.width > 0, img.size.height > 0 else {
    fputs("[svg2png] Failed to load valid SVG dimensions from \(inPath)\n", stderr)
    exit(1)
}
let pw = Int(ceil(img.size.width * scale)), ph = Int(ceil(img.size.height * scale))
let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0,
                          space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
    exit(1)
}
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
img.draw(in: NSRect(x: 0, y: 0, width: pw, height: ph), from: .zero, operation: .copy, fraction: 1.0)
NSGraphicsContext.restoreGraphicsState()

guard let cg = ctx.makeImage(),
      let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outPath) as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    exit(1)
}
CGImageDestinationAddImage(dest, cg, nil)
CGImageDestinationFinalize(dest)
print("[svg2png] \(inPath) (\(Int(img.size.width))x\(Int(img.size.height))) -> \(outPath) (\(pw)x\(ph))")
