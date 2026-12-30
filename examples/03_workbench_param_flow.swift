import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import AVFoundation
import AppKit

// ============================================================================
// Portfolio 03 — Flagship Product Workbench UI MG (Linear / Apple App Craft)
// 100% De-branded: macOS app shell, crisp vector tab icons, gliding active pill,
// fast typing, offscreen Settings popover (Aspect 16:9 + live Duration slider
// 4s -> 8s + live counter), tactile Generate click! · 1920x1080 @ 60fps · 5.60s
// ============================================================================

let W = 1920, H = 1080, FPS = 60
let DURATION: Double = 5.60
let TOTAL_FRAMES = Int(round(DURATION * Double(FPS)))

let baseDir = "/Users/f/.gemini/antigravity/scratch/portfolio-showcase"
let outMP4  = "\(baseDir)/output/03_product_workbench.mp4"
let outGIF  = "\(baseDir)/web/03_product_workbench.gif"
let cs = CGColorSpaceCreateDeviceRGB()

@inline(__always) func clamp01(_ x: Double) -> Double { min(1.0, max(0.0, x)) }
@inline(__always) func prog(_ t: Double, _ a: Double, _ b: Double) -> Double { b > a ? clamp01((t - a) / (b - a)) : (t >= b ? 1 : 0) }
@inline(__always) func lerp(_ a: Double, _ b: Double, _ p: Double) -> Double { a + (b - a) * p }
@inline(__always) func lerpCG(_ a: CGFloat, _ b: CGFloat, _ p: Double) -> CGFloat { a + (b - a) * CGFloat(p) }
func lerpRect(_ a: CGRect, _ b: CGRect, _ p: Double) -> CGRect { CGRect(x: lerpCG(a.minX, b.minX, p), y: lerpCG(a.minY, b.minY, p), width: lerpCG(a.width, b.width, p), height: lerpCG(a.height, b.height, p)) }
func easeOutCubic(_ x: Double) -> Double { let t = clamp01(x); return 1 - pow(1 - t, 3) }
func easeOutQuart(_ x: Double) -> Double { let t = clamp01(x); return 1 - pow(1 - t, 4) }
func easeInCubic(_ x: Double) -> Double { let t = clamp01(x); return t*t*t }
func easeInOutCubic(_ x: Double) -> Double { let t = clamp01(x); return t < 0.5 ? 4*t*t*t : 1 - pow(-2*t + 2, 3)/2 }
func quad(_ p0: CGPoint, _ c: CGPoint, _ p1: CGPoint, _ t: Double) -> CGPoint { let u = CGFloat(1-t), v = CGFloat(t); return CGPoint(x: u*u*p0.x + 2*u*v*c.x + v*v*p1.x, y: u*u*p0.y + 2*u*v*c.y + v*v*p1.y) }
func dip(_ t: Double, _ tc: Double) -> Double { let dt = t - tc; if dt < 0 || dt > 0.20 { return 0 }; return dt < 0.07 ? easeOutCubic(dt/0.07) : 1 - easeOutCubic((dt-0.07)/0.13) }
func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor { CGColor(colorSpace: cs, components: [r/255, g/255, b/255, a])! }
func mix(_ c0: (CGFloat,CGFloat,CGFloat), _ c1: (CGFloat,CGFloat,CGFloat), _ p: Double, a: CGFloat = 1.0) -> CGColor { let f = CGFloat(clamp01(p)); return rgba(c0.0+(c1.0-c0.0)*f, c0.1+(c1.1-c0.1)*f, c0.2+(c1.2-c0.2)*f, a) }
func makeFont(_ s: CGFloat, _ w: NSFont.Weight = .regular) -> CTFont { NSFont.systemFont(ofSize: s, weight: w) as CTFont }
func rrect(_ r: CGRect, _ rad: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: min(rad, r.width/2), cornerHeight: min(rad, r.height/2), transform: nil) }

func fillRR(_ ctx: CGContext, _ r: CGRect, _ rad: CGFloat, _ col: CGColor) { ctx.saveGState(); ctx.addPath(rrect(r, rad)); ctx.setFillColor(col); ctx.fillPath(); ctx.restoreGState() }
func strokeRR(_ ctx: CGContext, _ r: CGRect, _ rad: CGFloat, _ col: CGColor, _ lw: CGFloat = 1.0) { ctx.saveGState(); ctx.addPath(rrect(r, rad)); ctx.setStrokeColor(col); ctx.setLineWidth(lw); ctx.strokePath(); ctx.restoreGState() }
func cardRR(_ ctx: CGContext, _ r: CGRect, _ rad: CGFloat, fill: CGColor, border: CGColor? = nil, blur: CGFloat = 24, sy: CGFloat = 10, sa: CGFloat = 0.08) {
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: -sy), blur: blur, color: rgba(15, 23, 42, sa))
    ctx.addPath(rrect(r, rad)); ctx.setFillColor(fill); ctx.fillPath(); ctx.restoreGState()
    if let b = border { strokeRR(ctx, r, rad, b, 1.1) }
}
func measureW(_ s: String, _ font: CTFont) -> CGFloat {
    CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font])), nil, nil, nil))
}
func drawText(_ ctx: CGContext, _ s: String, x: CGFloat, cy: CGFloat, font: CTFont, color: CGColor, align: NSTextAlignment = .left) {
    guard !s.isEmpty else { return }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color]))
    let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)), capH = CTFontGetCapHeight(font)
    let dx = align == .center ? x - w/2 : (align == .right ? x - w : x)
    ctx.saveGState(); ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1); ctx.textPosition = CGPoint(x: dx, y: cy + capH/2); CTLineDraw(line, ctx); ctx.restoreGState()
}

// Crisp Vector Icons
func drawImageIcon(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ col: CGColor) {
    ctx.saveGState(); ctx.setStrokeColor(col); ctx.setLineWidth(1.6); ctx.setLineCap(.round); ctx.setLineJoin(.round)
    ctx.addPath(rrect(CGRect(x: cx-8, y: cy-6.5, width: 16, height: 13), 2.5)); ctx.strokePath()
    ctx.move(to: CGPoint(x: cx-6, y: cy+4.5)); ctx.addLine(to: CGPoint(x: cx-1.5, y: cy+0.2)); ctx.addLine(to: CGPoint(x: cx+1.8, y: cy+3.0)); ctx.addLine(to: CGPoint(x: cx+5.5, y: cy-0.5)); ctx.strokePath()
    ctx.restoreGState()
}
func drawCamIcon(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ col: CGColor) {
    ctx.saveGState(); ctx.setStrokeColor(col); ctx.setLineWidth(1.6); ctx.setLineCap(.round); ctx.setLineJoin(.round)
    ctx.addPath(rrect(CGRect(x: cx-8.5, y: cy-5.2, width: 11.5, height: 10.4), 2.2)); ctx.strokePath()
    let tri = CGMutablePath(); tri.move(to: CGPoint(x: cx+3.5, y: cy-1.8)); tri.addLine(to: CGPoint(x: cx+8.5, y: cy-4.8)); tri.addLine(to: CGPoint(x: cx+8.5, y: cy+4.8)); tri.addLine(to: CGPoint(x: cx+3.5, y: cy+1.8)); tri.closeSubpath()
    ctx.addPath(tri); ctx.strokePath(); ctx.restoreGState()
}
func drawNodesIcon(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ col: CGColor) {
    ctx.saveGState(); ctx.setStrokeColor(col); ctx.setLineWidth(1.6)
    ctx.addPath(rrect(CGRect(x: cx-8, y: cy-6.5, width: 6, height: 5), 1.2)); ctx.addPath(rrect(CGRect(x: cx+2, y: cy-6.5, width: 6, height: 5), 1.2)); ctx.addPath(rrect(CGRect(x: cx-3, y: cy+2, width: 6, height: 5), 1.2)); ctx.strokePath()
    ctx.move(to: CGPoint(x: cx-5, y: cy-1.5)); ctx.addLine(to: CGPoint(x: cx, y: cy+2)); ctx.move(to: CGPoint(x: cx+5, y: cy-1.5)); ctx.addLine(to: CGPoint(x: cx, y: cy+2)); ctx.strokePath(); ctx.restoreGState()
}
func drawBarsIcon(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ col: CGColor) {
    ctx.saveGState(); ctx.setStrokeColor(col); ctx.setLineWidth(1.8); ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: cx-5, y: cy+6)); ctx.addLine(to: CGPoint(x: cx-5, y: cy+1))
    ctx.move(to: CGPoint(x: cx, y: cy+6)); ctx.addLine(to: CGPoint(x: cx, y: cy-5))
    ctx.move(to: CGPoint(x: cx+5, y: cy+6)); ctx.addLine(to: CGPoint(x: cx+5, y: cy-2))
    ctx.strokePath(); ctx.restoreGState()
}
func drawSlidersIcon(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ col: CGColor) {
    ctx.saveGState(); ctx.setStrokeColor(col); ctx.setLineWidth(1.6); ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: cx-7, y: cy-4)); ctx.addLine(to: CGPoint(x: cx+7, y: cy-4))
    ctx.move(to: CGPoint(x: cx-7, y: cy+4)); ctx.addLine(to: CGPoint(x: cx+7, y: cy+4)); ctx.strokePath()
    ctx.setFillColor(col); ctx.fillEllipse(in: CGRect(x: cx-4, y: cy-6.5, width: 5, height: 5)); ctx.fillEllipse(in: CGRect(x: cx+1, y: cy+1.5, width: 5, height: 5)); ctx.restoreGState()
}
func drawCursor(_ ctx: CGContext, _ pt: CGPoint, _ d: Double) {
    ctx.saveGState(); ctx.translateBy(x: pt.x, y: pt.y); let sc = CGFloat(1 - 0.14*d); ctx.scaleBy(x: sc, y: sc)
    let p = CGMutablePath(); p.move(to: .zero); p.addLine(to: CGPoint(x:0,y:24)); p.addLine(to: CGPoint(x:5.8,y:18.6)); p.addLine(to: CGPoint(x:10.6,y:28)); p.addLine(to: CGPoint(x:14,y:26.2)); p.addLine(to: CGPoint(x:9.2,y:16.8)); p.addLine(to: CGPoint(x:16.8,y:16.8)); p.closeSubpath()
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width:0,height:-3), blur:7, color:rgba(0,0,0,0.25)); ctx.addPath(p); ctx.setFillColor(rgba(15,23,42,1)); ctx.fillPath(); ctx.restoreGState()
    ctx.addPath(p); ctx.setStrokeColor(rgba(255,255,255,1)); ctx.setLineWidth(2); ctx.setLineJoin(.round); ctx.strokePath(); ctx.restoreGState()
}

// App Window Geometry
let winR  = CGRect(x: 160, y: 74, width: 1600, height: 932)
let wbX: CGFloat = 310, wbW: CGFloat = 1300
let tabR  = CGRect(x: wbX, y: 218, width: wbW, height: 60)
let tabY  = tabR.midY
let cardR = CGRect(x: wbX, y: tabR.maxY, width: wbW, height: 292)
let btmY  = cardR.maxY - 46

let pill0 = CGRect(x: wbX + 10, y: tabY - 21, width: 154, height: 42)
let pill1 = CGRect(x: wbX + 172, y: tabY - 21, width: 176, height: 42)

let subR  = CGRect(x: cardR.maxX - 26 - 118, y: btmY - 24, width: 118, height: 48)
let setR  = CGRect(x: subR.minX - 18 - 220, y: btmY - 20, width: 220, height: 40)
let popR  = CGRect(x: setR.minX - 40, y: cardR.maxY + 12, width: 416, height: 274)

let arStrip = CGRect(x: popR.minX + 20, y: popR.minY + 46, width: popR.width - 40, height: 62)
let arCellW = (arStrip.width - 10) / 5.0
let sMinX = popR.minX + 24, sMaxX = popR.minX + 292, sY = popR.minY + 198
func sXFor(_ sec: Double) -> CGFloat { lerpCG(sMinX, sMaxX, clamp01((sec - 4.0) / 12.0)) }

// Beats (5.60s seamless loop!)
let tTab: Double = 0.50
let tType0: Double = 0.85, tType1: Double = 1.60
let tSetOpen: Double = 1.98, tPick169: Double = 2.52, tDrag0: Double = 2.86, tDrag1: Double = 3.44, tSetClose0: Double = 3.68, tSetClose1: Double = 3.86
let tSub: Double = 4.18

let ptRest   = CGPoint(x: 960, y: 740)
let ptTab    = CGPoint(x: pill1.midX, y: pill1.midY)
let ptSet    = CGPoint(x: setR.midX, y: setR.midY)
let pt169    = CGPoint(x: arStrip.minX + 5 + arCellW * 1.5, y: arStrip.midY)
let ptSl4    = CGPoint(x: sXFor(4.0), y: sY)
let ptSl10   = CGPoint(x: sXFor(10.0), y: sY)
let ptSub    = CGPoint(x: subR.midX, y: subR.midY)

func curPos(_ t: Double) -> CGPoint {
    if t < 0.10 { return ptRest }
    if t < tTab { return quad(ptRest, CGPoint(x: 680, y: 460), ptTab, easeInOutCubic(prog(t, 0.10, tTab - 0.03))) }
    if t < tSetOpen { return quad(ptTab, CGPoint(x: 920, y: 420), ptSet, easeInOutCubic(prog(t, 1.48, tSetOpen - 0.03))) }
    if t < tPick169 { return quad(ptSet, CGPoint(x: ptSet.x - 30, y: (ptSet.y + pt169.y)/2), pt169, easeInOutCubic(prog(t, tSetOpen + 0.16, tPick169 - 0.03))) }
    if t < tDrag0 { return quad(pt169, CGPoint(x: pt169.x - 16, y: (pt169.y + ptSl4.y)/2), ptSl4, easeInOutCubic(prog(t, tPick169 + 0.10, tDrag0 - 0.03))) }
    if t < tDrag1 { return CGPoint(x: lerpCG(ptSl4.x, ptSl10.x, easeInOutCubic(prog(t, tDrag0, tDrag1))), y: sY) }
    if t < tSub { return quad(ptSl10, CGPoint(x: ptSub.x - 30, y: ptSl10.y - 60), ptSub, easeInOutCubic(prog(t, tDrag1 + 0.16, tSub - 0.03))) }
    return quad(ptSub, CGPoint(x: 1200, y: 740), ptRest, easeInOutCubic(prog(t, 4.70, DURATION - 0.08)))
}

func cameraState(_ t: Double) -> (cx: CGFloat, cy: CGFloat, zoom: CGFloat) {
    // Keyframed smooth camera zoom & cursor/focus follow (Screen Studio / Apple keynote style)
    struct CamKF { let t: Double; let x: CGFloat; let y: CGFloat; let z: CGFloat }
    let kfs: [CamKF] = [
        CamKF(t: 0.00, x: 960,  y: 540, z: 1.00), // Wide establishing shot
        CamKF(t: 0.14, x: 960,  y: 540, z: 1.00),
        CamKF(t: 0.52, x: 640,  y: 335, z: 1.44), // Zoom & track onto Motion [Beta] tab click
        CamKF(t: 0.80, x: 660,  y: 345, z: 1.44),
        CamKF(t: 1.52, x: 860,  y: 410, z: 1.36), // Gentle pan right following prompt typing
        CamKF(t: 2.14, x: 1345, y: 648, z: 1.55), // Macro zoom onto Settings popover (Aspect + Slider)
        CamKF(t: 2.86, x: 1345, y: 656, z: 1.56),
        CamKF(t: 3.44, x: 1405, y: 660, z: 1.62), // Live track along Duration slider drag (4s -> 10s)
        CamKF(t: 3.72, x: 1405, y: 645, z: 1.58),
        CamKF(t: 4.16, x: 1390, y: 525, z: 1.50), // Track up to Submit pill click (✦ 260 ↑ -> Queued ✓)
        CamKF(t: 4.58, x: 1390, y: 525, z: 1.48),
        CamKF(t: 5.42, x: 960,  y: 540, z: 1.00), // Smooth pull-back to wide shot for seamless loop
        CamKF(t: 5.60, x: 960,  y: 540, z: 1.00),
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
    // Airy studio desk mesh background (always fills full viewport)
    let bg = CGGradient(colorsSpace: cs, colors: [rgba(238, 244, 255, 1), rgba(246, 248, 252, 1), rgba(236, 241, 249, 1)] as CFArray, locations: [0, 0.5, 1])!
    ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: W, y: H), options: [])

    // Apply smooth camera zoom & follow transform
    let cam = cameraState(t)
    ctx.saveGState()
    ctx.translateBy(x: CGFloat(W) / 2.0, y: CGFloat(H) / 2.0)
    ctx.scaleBy(x: cam.zoom, y: cam.zoom)
    ctx.translateBy(x: -cam.cx, y: -cam.cy)

    // macOS Desktop App Window Shell
    cardRR(ctx, winR, 26, fill: rgba(255, 255, 255, 0.98), border: rgba(203, 213, 225, 0.85), blur: 48, sy: 20, sa: 0.10)
    // Window Top Chrome Bar
    ctx.setFillColor(rgba(241, 245, 249, 0.9)); ctx.fill(CGRect(x: winR.minX, y: winR.minY + 56, width: winR.width, height: 1))
    for (i, c) in [rgba(248,113,113,0.9), rgba(251,191,36,0.9), rgba(52,211,153,0.9)].enumerated() {
        ctx.setFillColor(c); ctx.fillEllipse(in: CGRect(x: winR.minX + 26 + CGFloat(i*20), y: winR.minY + 23, width: 12, height: 12))
    }
    drawText(ctx, "Workspace  ·  Motion Studio", x: winR.midX, cy: winR.minY + 29, font: makeFont(14, .medium), color: rgba(100, 116, 139, 1.0), align: .center)

    // Subtle App Header inside Window
    drawText(ctx, "Create something in motion.", x: wbX, cy: 174, font: makeFont(30, .bold), color: rgba(15, 23, 42, 1.0))

    // Pale ice-blue fade-right tab bar
    ctx.saveGState(); ctx.addPath(rrect(CGRect(x: tabR.minX, y: tabR.minY, width: tabR.width, height: tabR.height + 24), 22)); ctx.clip()
    let tg = CGGradient(colorsSpace: cs, colors: [rgba(224, 238, 255, 0.95), rgba(236, 245, 255, 0.52), rgba(248, 250, 252, 0.0)] as CFArray, locations: [0, 0.50, 0.92])!
    ctx.drawLinearGradient(tg, start: CGPoint(x: tabR.minX, y: tabY), end: CGPoint(x: tabR.maxX, y: tabY), options: [])
    ctx.restoreGState()

    let resetP = easeInOutCubic(prog(t, 4.90, 5.45))
    let swP = easeInOutCubic(prog(t, tTab, tTab + 0.26)) * (1.0 - resetP)
    cardRR(ctx, lerpRect(pill0, pill1, swP), 16, fill: rgba(255, 255, 255, 1), border: rgba(226, 232, 240, 0.95), blur: 12, sy: 3, sa: 0.07)

    let c0 = mix((15,23,42),(71,85,105), swP), c1 = mix((71,85,105),(15,23,42), swP), muted = rgba(71,85,105,1)
    drawImageIcon(ctx, pill0.minX + 26, tabY, c0)
    drawText(ctx, "Visual", x: pill0.minX + 46, cy: tabY, font: makeFont(16.5, swP < 0.5 ? .semibold : .medium), color: c0)
    drawCamIcon(ctx, pill1.minX + 26, tabY, c1)
    drawText(ctx, "Motion", x: pill1.minX + 46, cy: tabY, font: makeFont(16.5, swP >= 0.5 ? .semibold : .medium), color: c1)
    let betaR = CGRect(x: pill1.maxX - 54, y: tabY - 10, width: 42, height: 20)
    fillRR(ctx, betaR, 10, rgba(255, 255, 255, 0.96)); strokeRR(ctx, betaR, 10, rgba(148, 163, 184, 0.6))
    drawText(ctx, "Beta", x: betaR.midX, cy: betaR.midY, font: makeFont(11, .medium), color: c1, align: .center)
    drawNodesIcon(ctx, pill1.maxX + 36, tabY, muted)
    drawText(ctx, "Diagram", x: pill1.maxX + 56, cy: tabY, font: makeFont(16.5, .medium), color: muted)
    drawBarsIcon(ctx, pill1.maxX + 162, tabY, muted)
    drawText(ctx, "Data", x: pill1.maxX + 180, cy: tabY, font: makeFont(16.5, .medium), color: muted)

    // White Input Card
    let focusP = (t >= tType0 && t < tSetOpen) ? 1.0 : 0.0
    cardRR(ctx, cardR, 22, fill: rgba(255, 255, 255, 1), border: mix((226,232,240), (147,197,253), focusP), blur: 28, sy: 10, sa: 0.065)

    // Attached Reference Thumbnail Chip + Dashed "+"
    let thR = CGRect(x: cardR.minX + 26, y: cardR.minY + 22, width: 82, height: 52)
    ctx.saveGState(); ctx.addPath(rrect(thR, 10)); ctx.clip()
    let thG = CGGradient(colorsSpace: cs, colors: [rgba(56,189,248,1), rgba(99,102,241,1)] as CFArray, locations: [0,1])!
    ctx.drawLinearGradient(thG, start: CGPoint(x: thR.minX, y: thR.minY), end: CGPoint(x: thR.maxX, y: thR.maxY), options: [])
    ctx.setFillColor(rgba(255,255,255,0.85)); ctx.fillEllipse(in: CGRect(x: thR.midX-10, y: thR.midY-10, width: 20, height: 20))
    ctx.restoreGState()
    strokeRR(ctx, thR, 10, rgba(203,213,225,0.9))

    let plusR = CGRect(x: thR.maxX + 12, y: thR.minY, width: 52, height: 52)
    ctx.saveGState(); ctx.setStrokeColor(rgba(203, 213, 225, 1)); ctx.setLineWidth(1.4); ctx.setLineDash(phase: 0, lengths: [4, 3])
    ctx.addPath(rrect(plusR, 12)); ctx.strokePath(); ctx.restoreGState()
    drawText(ctx, "+", x: plusR.midX, cy: plusR.midY - 1, font: makeFont(22, .light), color: rgba(100, 116, 139, 1), align: .center)

    // Prompt Typing (resets cleanly at loop end)
    let pLine1 = "Animate modular glass components assembling smoothly in 3D space,"
    let pLine2 = "with soft studio rim lighting and crisp easing transitions."
    let pFull  = pLine1 + " " + pLine2
    let typed = resetP > 0.5 ? 0 : Int(floor(Double(pFull.count) * prog(t, tType0, tType1)))
    let pFont = makeFont(19.5, .regular)
    if typed == 0 {
        drawText(ctx, "Describe the motion, camera pacing, and final composition...", x: cardR.minX + 28, cy: cardR.minY + 114, font: pFont, color: rgba(148, 163, 184, 1))
    } else {
        let s1 = String(pLine1.prefix(min(typed, pLine1.count)))
        drawText(ctx, s1, x: cardR.minX + 28, cy: cardR.minY + 114, font: pFont, color: rgba(15, 23, 42, 1))
        if typed > pLine1.count + 1 {
            let s2 = String(pLine2.prefix(min(typed - pLine1.count - 1, pLine2.count)))
            drawText(ctx, s2, x: cardR.minX + 28, cy: cardR.minY + 144, font: pFont, color: rgba(15, 23, 42, 1))
        }
    }

    // Bottom Controls
    let curSec = resetP > 0.5 ? 4.0 : lerp(4.0, 10.0, easeInOutCubic(prog(t, tDrag0, tDrag1)))
    let is169 = t >= tPick169 && resetP < 0.5
    let credits = Int(round(lerp(120, 260, (curSec - 4.0) / 6.0)))

    if t >= tSetOpen && t <= tSetClose1 { fillRR(ctx, setR, 10, rgba(241, 245, 249, 1)) }
    drawSlidersIcon(ctx, setR.minX + 20, btmY, rgba(30, 41, 59, 1))
    drawText(ctx, "\(is169 ? "16:9" : "Auto") · 1080p · \(Int(round(curSec)))s ⌄", x: setR.minX + 38, cy: btmY, font: makeFont(15.5, .medium), color: rgba(30, 41, 59, 1))

    // Morphing Submit Pill
    let sW = lerpCG(48, 118, swP)
    let sR = CGRect(x: cardR.maxX - 26 - sW, y: btmY - 24, width: sW, height: 48)
    let actP = typed > 0 ? 1.0 : 0.0
    let sDip = dip(t, tSub)
    ctx.saveGState()
    if sDip > 0.01 { let sc = CGFloat(1 - 0.06*sDip); ctx.translateBy(x: sR.midX, y: sR.midY); ctx.scaleBy(x: sc, y: sc); ctx.translateBy(x: -sR.midX, y: -sR.midY) }
    fillRR(ctx, sR, 24, mix((235,240,246), (15,23,42), actP))
    let fg = mix((71,85,105), (255,255,255), actP)
    if swP > 0.3 { drawText(ctx, (t >= tSub + 0.06 && resetP < 0.5) ? "Queued ✓" : "✦ \(credits) ↑", x: sR.midX, cy: btmY, font: makeFont(15, .semibold), color: fg, align: .center) }
    else { drawText(ctx, "↑", x: sR.midX, cy: btmY, font: makeFont(18, .semibold), color: fg, align: .center) }
    ctx.restoreGState()

    // Subtle Recent Outputs Strip at Bottom of Window (makes the workspace feel genuinely alive!)
    drawText(ctx, "RECENT RENDERS", x: wbX, cy: cardR.maxY + 46, font: makeFont(12, .semibold), color: rgba(148, 163, 184, 1.0))
    let recColors: [(CGColor, CGColor, String)] = [
        (rgba(56,189,248,1), rgba(59,130,246,1), "Kinetic Intro · 60fps"),
        (rgba(251,146,60,1), rgba(239,68,68,1),  "Palette Study · 4:5"),
        (rgba(52,211,153,1), rgba(13,148,136,1), "Node Flow · Vector"),
        (rgba(167,139,250,1), rgba(99,102,241,1),"Glass Iso · 1080p")
    ]
    for (i, rc) in recColors.enumerated() {
        let rr = CGRect(x: wbX + CGFloat(i)*332, y: cardR.maxY + 68, width: 304, height: 186)
        cardRR(ctx, rr, 16, fill: rgba(255,255,255,1), border: rgba(226,232,240,0.9), blur: 14, sy: 5, sa: 0.05)
        let art = CGRect(x: rr.minX + 10, y: rr.minY + 10, width: rr.width - 20, height: 128)
        ctx.saveGState(); ctx.addPath(rrect(art, 10)); ctx.clip()
        let g = CGGradient(colorsSpace: cs, colors: [rc.0, rc.1] as CFArray, locations: [0,1])!
        ctx.drawLinearGradient(g, start: CGPoint(x: art.minX, y: art.minY), end: CGPoint(x: art.maxX, y: art.maxY), options: [])
        ctx.setFillColor(rgba(255,255,255,0.22)); ctx.fillEllipse(in: CGRect(x: art.midX-34, y: art.midY-34, width: 68, height: 68))
        ctx.restoreGState()
        drawText(ctx, rc.2, x: rr.minX + 14, cy: rr.maxY - 24, font: makeFont(13.5, .medium), color: rgba(51,65,85,1))
    }

    // Offscreen-Clean Settings Popover (Aspect Ratio + Live Duration Slider!)
    if t >= tSetOpen && t <= tSetClose1 {
        let p = t < tSetClose0 ? easeOutQuart(prog(t, tSetOpen, tSetOpen + 0.22)) : 1.0 - easeInCubic(prog(t, tSetClose0, tSetClose1))
        ctx.saveGState(); ctx.setAlpha(CGFloat(p))
        let r = popR.offsetBy(dx: 0, dy: lerpCG(-10, 0, p))
        cardRR(ctx, r, 18, fill: rgba(255,255,255,1), border: rgba(226,232,240,0.95), blur: 32, sy: 14, sa: 0.14)

        drawText(ctx, "Aspect ratio", x: r.minX + 20, cy: r.minY + 26, font: makeFont(15, .semibold), color: rgba(15,23,42,1))
        let strip = CGRect(x: r.minX + 20, y: r.minY + 46, width: r.width - 40, height: 62)
        fillRR(ctx, strip, 14, rgba(248, 250, 252, 1))
        let selP = easeInOutCubic(prog(t, tPick169, tPick169 + 0.18))
        cardRR(ctx, CGRect(x: lerpCG(strip.minX + 5, strip.minX + 5 + arCellW, selP), y: strip.minY + 5, width: arCellW, height: strip.height - 10), 10, fill: rgba(255,255,255,1), border: rgba(226,232,240,0.95), blur: 6, sy: 2, sa: 0.06)
        for (i, lbl) in ["Auto", "16:9", "1:1", "4:3", "9:16"].enumerated() {
            let isA = (i == 0 && !is169) || (i == 1 && is169)
            drawText(ctx, lbl, x: strip.minX + 5 + (CGFloat(i)+0.5)*arCellW, cy: strip.midY, font: makeFont(13.5, isA ? .semibold : .regular), color: isA ? rgba(15,23,42,1) : rgba(100,116,139,1), align: .center)
        }

        // Duration Slider
        drawText(ctx, "Duration", x: r.minX + 20, cy: r.minY + 144, font: makeFont(15, .semibold), color: rgba(15,23,42,1))
        let sy = r.minY + 188, tx0 = r.minX + 24, tx1 = r.minX + 286
        let tx = lerpCG(tx0, tx1, clamp01((curSec - 4.0) / 12.0))
        fillRR(ctx, CGRect(x: tx0, y: sy - 3, width: tx1 - tx0, height: 6), 3, rgba(226,232,240,1))
        fillRR(ctx, CGRect(x: tx0, y: sy - 3, width: max(8, tx - tx0), height: 6), 3, rgba(15,23,42,1))
        fillRR(ctx, CGRect(x: tx - 9, y: sy - 9, width: 18, height: 18), 9, rgba(15,23,42,1))
        let durB = CGRect(x: r.maxX - 20 - 82, y: sy - 19, width: 82, height: 38)
        fillRR(ctx, durB, 10, rgba(15,23,42,1))
        drawText(ctx, "\(Int(round(curSec))) s", x: durB.midX, cy: durB.midY, font: makeFont(15, .semibold), color: rgba(255,255,255,1), align: .center)
        ctx.restoreGState()
    }

    let cDip = max(max(dip(t, tTab), dip(t, tSetOpen)), max(dip(t, tPick169), max(dip(t, tSub), (t >= tDrag0 && t <= tDrag1 ? 0.8 : 0.0))))
    drawCursor(ctx, curPos(t), cDip)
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
print("OK 03_product_workbench v2")
