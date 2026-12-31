import Foundation
import CoreGraphics
import CoreText
import AppKit

// ============================================================================
// WebUIScene.swift — Native Swift Decoder & CoreGraphics Renderer for ui.json
// Decodes scenes emitted by scripts/extract-ui.cjs, maps viewport CSS pixels
// onto the 1920x1080 DemoEngine canvas with aspect-fit centering, renders box,
// text, and SVG layers deterministically, and reports unsupported layers
// explicitly without ever masking them behind a full-page screenshot.
// ============================================================================

public struct WebUIScene: Codable {
    public let version: Int
    public let width: Double
    public let height: Double
    public let background: String
    public let stats: [String: Int]?
    public let warnings: [String]?
    public var components: [WebUIComponent]
    public var styles: [WebUIStyle]
    public var layers: [WebUILayer]

    public static func load(from path: String) throws -> WebUIScene {
        let resolved = resolveRepoRelativePath(path)
        let data = try Data(contentsOf: URL(fileURLWithPath: resolved))
        let scene = try JSONDecoder().decode(WebUIScene.self, from: data)
        guard scene.version == 1 else {
            throw WebUIError.unsupportedVersion(scene.version)
        }
        guard scene.width > 0 && scene.height > 0 else {
            throw WebUIError.invalidViewport(scene.width, scene.height)
        }
        return scene
    }

    public func findTargets(label: String? = nil, type: String? = nil) -> [WebUIComponent] {
        components.filter { comp in
            guard comp.target != nil, comp.disabled != true else { return false }
            if let type, comp.type != type { return false }
            if let label, comp.label != label { return false }
            return true
        }
    }

    public func findSingleTarget(label: String, type: String) throws -> WebUIComponent {
        let matches = findTargets(label: label, type: type)
        guard matches.count == 1 else {
            throw WebUIError.ambiguousTarget(label: label, type: type, count: matches.count)
        }
        return matches[0]
    }

    /// Copy-on-write style duplication before mutating a single layer's style.
    public mutating func duplicateStyle(forLayer layerIndex: Int) -> Int {
        let oldID = layers[layerIndex].style
        let newID = styles.count
        styles.append(styles[oldID])
        layers[layerIndex].style = newID
        return newID
    }

    /// Replace the visible text of a component's text layer without touching other layers.
    @discardableResult
    public mutating func setComponentText(componentID: Int, matching oldText: String? = nil, to newText: String) -> Int? {
        guard componentID >= 0 && componentID < components.count else { return nil }
        for layerIdx in components[componentID].parts {
            guard layerIdx >= 0 && layerIdx < layers.count else { continue }
            if layers[layerIdx].kind == "text" {
                if let oldText, layers[layerIdx].text != oldText { continue }
                layers[layerIdx].text = newText
                components[componentID].label = newText
                return layerIdx
            }
        }
        return nil
    }

    /// Translate a component together with all of its owned layers, clips, and click target.
    public mutating func translateComponent(componentID: Int, dx: Double, dy: Double) {
        guard componentID >= 0 && componentID < components.count else { return }
        if components[componentID].box.count == 4 {
            components[componentID].box[0] += dx
            components[componentID].box[1] += dy
        }
        if var t = components[componentID].target, t.count == 2 {
            t[0] += dx
            t[1] += dy
            components[componentID].target = t
        }
        for layerIdx in components[componentID].parts where layerIdx >= 0 && layerIdx < layers.count {
            if layers[layerIdx].box.count == 4 {
                layers[layerIdx].box[0] += dx
                layers[layerIdx].box[1] += dy
            }
            if var c = layers[layerIdx].clip, c.count == 4 {
                c[0] += dx
                c[1] += dy
                layers[layerIdx].clip = c
            }
        }
    }
}

public struct WebUIComponent: Codable {
    public let id: Int
    public let type: String
    public var box: [Double]
    public var parts: [Int]
    public let parent: Int?
    public var target: [Double]?
    public let obscured: Bool?
    public let disabled: Bool?
    public let expanded: Bool?
    public var label: String?

    public var cgRect: CGRect {
        guard box.count == 4 else { return .zero }
        return CGRect(x: box[0], y: box[1], width: box[2], height: box[3])
    }

    public var targetPoint: CGPoint? {
        guard let t = target, t.count == 2 else { return nil }
        return CGPoint(x: t[0], y: t[1])
    }
}

public struct WebUIStyle: Codable {
    public var backgroundColor: String?
    public var backgroundImage: String?
    public var borderTop: String?
    public var borderRight: String?
    public var borderBottom: String?
    public var borderLeft: String?
    public var borderRadius: String?
    public var boxShadow: String?
    public var opacity: Double?
    public var fontFamily: String?
    public var fontSize: String?
    public var fontWeight: String?
    public var fontStyle: String?
    public var color: String?
    public var letterSpacing: String?
    public var textTransform: String?
    public var textDecoration: String?
    public var overflow: String?
    public var textOverflow: String?
}

public struct WebUILayer: Codable {
    public let owner: Int
    public let kind: String
    public var box: [Double]
    public var clip: [Double]?
    public var style: Int
    public var text: String?
    public var shapes: [WebUISVGShape]?
    public var assetType: String?

    public var cgRect: CGRect {
        guard box.count == 4 else { return .zero }
        return CGRect(x: box[0], y: box[1], width: box[2], height: box[3])
    }

    public var clipRect: CGRect? {
        guard let c = clip, c.count == 4 else { return nil }
        return CGRect(x: c[0], y: c[1], width: c[2], height: c[3])
    }
}

public struct WebUISVGShape: Codable {
    public let tag: String
    public let attrs: [String: String]
}

public enum WebUIError: Error, CustomStringConvertible {
    case unsupportedVersion(Int)
    case invalidViewport(Double, Double)
    case ambiguousTarget(label: String, type: String, count: Int)

    public var description: String {
        switch self {
        case .unsupportedVersion(let v): return "Unsupported ui.json version: \(v) (expected 1)"
        case .invalidViewport(let w, let h): return "Invalid ui.json viewport: \(w)x\(h)"
        case .ambiguousTarget(let l, let t, let c): return "Expected 1 target with type='\(t)' label='\(l)', found \(c)"
        }
    }
}

// MARK: - Unified Viewport-to-Canvas Coordinate Transform
// Maps CSS pixels from viewport top-left to 1920x1080 logical canvas:
//   s  = min(canvasW / W, canvasH / H)
//   ox = (canvasW - W * s) / 2
//   oy = (canvasH - H * s) / 2
// Controls, clips, and cursor all use this transform; CameraRig applies last.
public struct WebUILayoutTransform {
    public let viewportW: CGFloat
    public let viewportH: CGFloat
    public let canvasW: CGFloat
    public let canvasH: CGFloat
    public let scale: CGFloat
    public let offsetX: CGFloat
    public let offsetY: CGFloat

    public init(viewportWidth: Double, viewportHeight: Double, canvasWidth: CGFloat = 1920, canvasHeight: CGFloat = 1080) {
        self.viewportW = CGFloat(viewportWidth)
        self.viewportH = CGFloat(viewportHeight)
        self.canvasW = canvasWidth
        self.canvasH = canvasHeight
        self.scale = min(canvasWidth / CGFloat(viewportWidth), canvasHeight / CGFloat(viewportHeight))
        self.offsetX = (canvasWidth - CGFloat(viewportWidth) * self.scale) / 2.0
        self.offsetY = (canvasHeight - CGFloat(viewportHeight) * self.scale) / 2.0
    }

    public init(scene: WebUIScene, canvasWidth: CGFloat = 1920, canvasHeight: CGFloat = 1080) {
        self.init(viewportWidth: scene.width, viewportHeight: scene.height, canvasWidth: canvasWidth, canvasHeight: canvasHeight)
    }

    public func mapPoint(_ pt: CGPoint) -> CGPoint {
        CGPoint(x: offsetX + pt.x * scale, y: offsetY + pt.y * scale)
    }

    public func mapPoint(x: Double, y: Double) -> CGPoint {
        CGPoint(x: offsetX + CGFloat(x) * scale, y: offsetY + CGFloat(y) * scale)
    }

    public func mapRect(_ r: CGRect) -> CGRect {
        CGRect(x: offsetX + r.minX * scale, y: offsetY + r.minY * scale,
               width: r.width * scale, height: r.height * scale)
    }

    public var viewportCanvasRect: CGRect {
        CGRect(x: offsetX, y: offsetY, width: viewportW * scale, height: viewportH * scale)
    }

    public func apply(to ctx: CGContext) {
        ctx.translateBy(x: offsetX, y: offsetY)
        ctx.scaleBy(x: scale, y: scale)
    }
}

// MARK: - Explicit Unsupported Layer Reporting
public struct WebUIUnsupportedEntry: CustomStringConvertible {
    public let layerIndex: Int
    public let ownerID: Int
    public let kind: String
    public let reason: String

    public var description: String {
        "layer #\(layerIndex) (owner #\(ownerID), kind=\(kind)): \(reason)"
    }
}

public struct WebUIRenderReport {
    public var renderedLayers: Int = 0
    public var unsupported: [WebUIUnsupportedEntry] = []

    public func printSummary(prefix: String = "[WebUIRenderer]") {
        print("\(prefix) rendered \(renderedLayers) layers, \(unsupported.count) unsupported")
        for item in unsupported {
            print("  [UNSUPPORTED] \(item)")
        }
    }
}

// MARK: - CSS Parsers
public struct WebUIColor {
    public let r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat
    public var cgColor: CGColor {
        CGColor(colorSpace: demoColorSpace, components: [r, g, b, a])!
    }
    public var isVisible: Bool { a > 0.001 }
}

public func parseCSSColor(_ raw: String?) -> WebUIColor? {
    guard let raw else { return nil }
    let s = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    if s.isEmpty || s == "none" || s == "transparent" { return nil }
    if s == "white" { return WebUIColor(r: 1, g: 1, b: 1, a: 1) }
    if s == "black" { return WebUIColor(r: 0, g: 0, b: 0, a: 1) }

    if s.hasPrefix("rgba(") || s.hasPrefix("rgb(") {
        guard let open = s.firstIndex(of: "("), let close = s.lastIndex(of: ")") else { return nil }
        let body = s[s.index(after: open)..<close]
        let cleaned = body.replacingOccurrences(of: "/", with: " ").replacingOccurrences(of: ",", with: " ")
        let parts = cleaned.split(whereSeparator: { $0.isWhitespace }).compactMap { Double($0) }
        guard parts.count >= 3 else { return nil }
        let a = parts.count >= 4 ? CGFloat(parts[3]) : 1.0
        return WebUIColor(r: CGFloat(parts[0]) / 255.0, g: CGFloat(parts[1]) / 255.0, b: CGFloat(parts[2]) / 255.0, a: a)
    }

    if s.hasPrefix("#") {
        let hex = String(s.dropFirst())
        var v: UInt64 = 0
        guard Scanner(string: hex).scanHexInt64(&v) else { return nil }
        if hex.count == 6 {
            return WebUIColor(r: CGFloat((v >> 16) & 0xFF) / 255.0,
                              g: CGFloat((v >> 8) & 0xFF) / 255.0,
                              b: CGFloat(v & 0xFF) / 255.0, a: 1.0)
        } else if hex.count == 8 {
            return WebUIColor(r: CGFloat((v >> 24) & 0xFF) / 255.0,
                              g: CGFloat((v >> 16) & 0xFF) / 255.0,
                              b: CGFloat((v >> 8) & 0xFF) / 255.0,
                              a: CGFloat(v & 0xFF) / 255.0)
        } else if hex.count == 3 {
            let r = CGFloat((v >> 8) & 0xF) / 15.0
            let g = CGFloat((v >> 4) & 0xF) / 15.0
            let b = CGFloat(v & 0xF) / 15.0
            return WebUIColor(r: r, g: g, b: b, a: 1.0)
        }
    }
    return nil
}

private func parsePX(_ raw: String?, fallback: CGFloat = 0) -> CGFloat {
    guard let raw else { return fallback }
    let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if s.hasSuffix("px"), let v = Double(s.dropLast(2)) { return CGFloat(v) }
    if let v = Double(s) { return CGFloat(v) }
    return fallback
}

private struct CornerRadii {
    var tl: CGFloat, tr: CGFloat, br: CGFloat, bl: CGFloat
    var isZero: Bool { tl == 0 && tr == 0 && br == 0 && bl == 0 }
}

private func parseBorderRadius(_ raw: String?, rect: CGRect) -> CornerRadii {
    guard let raw, !raw.isEmpty else { return CornerRadii(tl: 0, tr: 0, br: 0, bl: 0) }
    let main = raw.split(separator: "/").first.map(String.init) ?? raw
    let tokens = main.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    let minDim = min(rect.width, rect.height)
    func eval(_ tok: String) -> CGFloat {
        if tok.hasSuffix("%"), let pct = Double(tok.dropLast()) {
            return minDim * CGFloat(pct / 100.0)
        }
        return parsePX(tok, fallback: 0)
    }
    let vals = tokens.map(eval)
    let tl, tr, br, bl: CGFloat
    switch vals.count {
    case 1: tl = vals[0]; tr = vals[0]; br = vals[0]; bl = vals[0]
    case 2: tl = vals[0]; tr = vals[1]; br = vals[0]; bl = vals[1]
    case 3: tl = vals[0]; tr = vals[1]; br = vals[2]; bl = vals[1]
    case 4...: tl = vals[0]; tr = vals[1]; br = vals[2]; bl = vals[3]
    default: tl = 0; tr = 0; br = 0; bl = 0
    }
    // CSS corner overlap clamping
    let sumTop = tl + tr, sumBot = bl + br, sumLeft = tl + bl, sumRight = tr + br
    var f: CGFloat = 1.0
    if sumTop > rect.width && sumTop > 0 { f = min(f, rect.width / sumTop) }
    if sumBot > rect.width && sumBot > 0 { f = min(f, rect.width / sumBot) }
    if sumLeft > rect.height && sumLeft > 0 { f = min(f, rect.height / sumLeft) }
    if sumRight > rect.height && sumRight > 0 { f = min(f, rect.height / sumRight) }
    return CornerRadii(tl: max(0, tl * f), tr: max(0, tr * f), br: max(0, br * f), bl: max(0, bl * f))
}

private func makeRoundedRectPath(_ r: CGRect, radii: CornerRadii) -> CGPath {
    if radii.isZero { return CGPath(rect: r, transform: nil) }
    let p = CGMutablePath()
    p.move(to: CGPoint(x: r.minX + radii.tl, y: r.minY))
    p.addLine(to: CGPoint(x: r.maxX - radii.tr, y: r.minY))
    if radii.tr > 0 {
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.minY),
                 tangent2End: CGPoint(x: r.maxX, y: r.minY + radii.tr), radius: radii.tr)
    }
    p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - radii.br))
    if radii.br > 0 {
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY),
                 tangent2End: CGPoint(x: r.maxX - radii.br, y: r.maxY), radius: radii.br)
    }
    p.addLine(to: CGPoint(x: r.minX + radii.bl, y: r.maxY))
    if radii.bl > 0 {
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY),
                 tangent2End: CGPoint(x: r.minX, y: r.maxY - radii.bl), radius: radii.bl)
    }
    p.addLine(to: CGPoint(x: r.minX, y: r.minY + radii.tl))
    if radii.tl > 0 {
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY),
                 tangent2End: CGPoint(x: r.minX + radii.tl, y: r.minY), radius: radii.tl)
    }
    p.closeSubpath()
    return p
}

private struct CSSBorderSide {
    let width: CGFloat
    let color: WebUIColor
}

private func parseBorderSide(_ raw: String?) -> CSSBorderSide? {
    guard let raw, !raw.isEmpty else { return nil }
    // e.g. "1px solid rgba(31, 35, 40, 0.15)"
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let firstSpace = trimmed.firstIndex(of: " ") else { return nil }
    let width = parsePX(String(trimmed[..<firstSpace]), fallback: 0)
    guard width > 0 else { return nil }
    let rest = String(trimmed[trimmed.index(after: firstSpace)...]).trimmingCharacters(in: .whitespaces)
    if let colorStart = rest.range(of: "rgb") ?? rest.range(of: "#") {
        let colorStr = String(rest[colorStart.lowerBound...])
        if let col = parseCSSColor(colorStr), col.isVisible {
            return CSSBorderSide(width: width, color: col)
        }
    }
    return nil
}

private struct CSSBoxShadow {
    let color: WebUIColor
    let ox: CGFloat
    let oy: CGFloat
    let blur: CGFloat
    let spread: CGFloat
    let inset: Bool
}

private func splitTopLevelCommas(_ s: String) -> [String] {
    var out: [String] = []
    var current = ""
    var depth = 0
    for ch in s {
        if ch == "(" { depth += 1 }
        else if ch == ")" { depth = max(0, depth - 1) }
        if ch == "," && depth == 0 {
            out.append(current.trimmingCharacters(in: .whitespacesAndNewlines))
            current = ""
        } else {
            current.append(ch)
        }
    }
    if !current.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        out.append(current.trimmingCharacters(in: .whitespacesAndNewlines))
    }
    return out
}

private func parseBoxShadows(_ raw: String?) -> [CSSBoxShadow] {
    guard let raw, !raw.isEmpty, raw != "none" else { return [] }
    var result: [CSSBoxShadow] = []
    for part in splitTopLevelCommas(raw) {
        var rest = part
        var color: WebUIColor?
        // Computed CSS boxShadow usually starts with rgb(...) or rgba(...)
        if let rgbRange = rest.range(of: #"rgba?\([^)]+\)"#, options: .regularExpression) {
            color = parseCSSColor(String(rest[rgbRange]))
            rest.removeSubrange(rgbRange)
        }
        let tokens = rest.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        let inset = tokens.contains("inset")
        let nums = tokens.filter { $0 != "inset" }.map { parsePX($0, fallback: 0) }
        guard let col = color, col.isVisible, nums.count >= 2 else { continue }
        let ox = nums[0], oy = nums[1]
        let blur = nums.count >= 3 ? nums[2] : 0
        let spread = nums.count >= 4 ? nums[3] : 0
        result.append(CSSBoxShadow(color: col, ox: ox, oy: oy, blur: blur, spread: spread, inset: inset))
    }
    return result
}

// MARK: - SVG Path Parser (Full SVG 1.1 Commands Including Elliptical Arcs)
private struct SVGPathScanner {
    let chars: [Character]
    var idx: Int = 0

    init(_ d: String) { self.chars = Array(d) }

    mutating func skipSeparators() {
        while idx < chars.count && (chars[idx].isWhitespace || chars[idx] == ",") { idx += 1 }
    }

    var isAtEnd: Bool { idx >= chars.count }

    func peekIsCommand() -> Bool {
        guard idx < chars.count else { return false }
        let c = chars[idx]
        return c.isLetter && c != "e" && c != "E"
    }

    mutating func nextCommand() -> Character? {
        skipSeparators()
        guard idx < chars.count, chars[idx].isLetter else { return nil }
        let c = chars[idx]; idx += 1
        return c
    }

    mutating func nextFlag() -> Int? {
        skipSeparators()
        guard idx < chars.count, chars[idx] == "0" || chars[idx] == "1" else { return nil }
        let v = chars[idx] == "1" ? 1 : 0
        idx += 1
        return v
    }

    mutating func nextNumber() -> CGFloat? {
        skipSeparators()
        guard idx < chars.count else { return nil }
        let start = idx
        if chars[idx] == "+" || chars[idx] == "-" { idx += 1 }
        var hasDigits = false
        while idx < chars.count && chars[idx].isNumber { hasDigits = true; idx += 1 }
        if idx < chars.count && chars[idx] == "." {
            idx += 1
            while idx < chars.count && chars[idx].isNumber { hasDigits = true; idx += 1 }
        }
        guard hasDigits else { idx = start; return nil }
        if idx < chars.count && (chars[idx] == "e" || chars[idx] == "E") {
            let expStart = idx
            idx += 1
            if idx < chars.count && (chars[idx] == "+" || chars[idx] == "-") { idx += 1 }
            var hasExpDigits = false
            while idx < chars.count && chars[idx].isNumber { hasExpDigits = true; idx += 1 }
            if !hasExpDigits { idx = expStart }
        }
        return Double(String(chars[start..<idx])).map { CGFloat($0) }
    }
}

private func appendSVGArc(to path: CGMutablePath, from p1: CGPoint, rx rawRx: CGFloat, ry rawRy: CGFloat,
                          xAxisRotation deg: CGFloat, largeArc: Bool, sweep: Bool, to p2: CGPoint) {
    if abs(p1.x - p2.x) < 1e-6 && abs(p1.y - p2.y) < 1e-6 { return }
    var rx = abs(rawRx), ry = abs(rawRy)
    if rx < 1e-6 || ry < 1e-6 {
        path.addLine(to: p2)
        return
    }
    let phi = deg * .pi / 180.0
    let cosPhi = cos(phi), sinPhi = sin(phi)
    let dx2 = (p1.x - p2.x) / 2.0
    let dy2 = (p1.y - p2.y) / 2.0
    let x1p = cosPhi * dx2 + sinPhi * dy2
    let y1p = -sinPhi * dx2 + cosPhi * dy2

    let rxSq = rx * rx, rySq = ry * ry
    let x1pSq = x1p * x1p, y1pSq = y1p * y1p
    let lambda = x1pSq / rxSq + y1pSq / rySq
    if lambda > 1.0 {
        let s = sqrt(lambda)
        rx *= s; ry *= s
    }
    let rxs = rx * rx, rys = ry * ry
    let num = max(0.0, rxs * rys - rxs * y1pSq - rys * x1pSq)
    let den = rxs * y1pSq + rys * x1pSq
    let coef = (largeArc == sweep ? -1.0 : 1.0) * sqrt(den > 1e-12 ? num / den : 0.0)
    let cxp = coef * (rx * y1p / ry)
    let cyp = coef * (-ry * x1p / rx)

    let cx = cosPhi * cxp - sinPhi * cyp + (p1.x + p2.x) / 2.0
    let cy = sinPhi * cxp + cosPhi * cyp + (p1.y + p2.y) / 2.0

    func angleBetween(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
        let dot = ux * vx + uy * vy
        let len = sqrt((ux * ux + uy * uy) * (vx * vx + vy * vy))
        let ratio = max(-1.0, min(1.0, len > 1e-12 ? dot / len : 1.0))
        let sign: CGFloat = (ux * vy - uy * vx) < 0 ? -1.0 : 1.0
        return sign * acos(ratio)
    }

    let ux = (x1p - cxp) / rx, uy = (y1p - cyp) / ry
    let vx = (-x1p - cxp) / rx, vy = (-y1p - cyp) / ry
    let theta1 = angleBetween(1, 0, ux, uy)
    var dTheta = angleBetween(ux, uy, vx, vy)
    if !sweep && dTheta > 0 { dTheta -= 2.0 * .pi }
    else if sweep && dTheta < 0 { dTheta += 2.0 * .pi }

    let segs = max(1, Int(ceil(abs(dTheta) / (.pi / 2.0))))
    let delta = dTheta / CGFloat(segs)
    let alpha = (4.0 / 3.0) * tan(delta / 4.0)

    func ellipsePt(_ t: CGFloat) -> CGPoint {
        let ct = cos(t), st = sin(t)
        return CGPoint(x: cx + cosPhi * rx * ct - sinPhi * ry * st,
                       y: cy + sinPhi * rx * ct + cosPhi * ry * st)
    }
    func ellipseDeriv(_ t: CGFloat) -> CGPoint {
        let ct = cos(t), st = sin(t)
        return CGPoint(x: -cosPhi * rx * st - sinPhi * ry * ct,
                       y: -sinPhi * rx * st + cosPhi * ry * ct)
    }

    var t0 = theta1
    for _ in 0..<segs {
        let t1 = t0 + delta
        let e0 = ellipsePt(t0), e1 = ellipsePt(t1)
        let d0 = ellipseDeriv(t0), d1 = ellipseDeriv(t1)
        let cp1 = CGPoint(x: e0.x + alpha * d0.x, y: e0.y + alpha * d0.y)
        let cp2 = CGPoint(x: e1.x - alpha * d1.x, y: e1.y - alpha * d1.y)
        path.addCurve(to: e1, control1: cp1, control2: cp2)
        t0 = t1
    }
}

public func parseSVGPath(_ d: String) -> CGPath {
    let path = CGMutablePath()
    var sc = SVGPathScanner(d)
    var cur = CGPoint.zero
    var startPt = CGPoint.zero
    var lastCtrl: CGPoint? = nil
    var lastCmd: Character = " "
    var cmd: Character = " "

    while true {
        sc.skipSeparators()
        if sc.isAtEnd { break }
        if sc.peekIsCommand(), let next = sc.nextCommand() {
            cmd = next
        } else if cmd == "M" {
            cmd = "L"
        } else if cmd == "m" {
            cmd = "l"
        } else if cmd == " " {
            break
        }

        switch cmd {
        case "M", "m":
            guard let x = sc.nextNumber(), let y = sc.nextNumber() else { return path }
            cur = (cmd == "m") ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
            path.move(to: cur)
            startPt = cur
            lastCtrl = nil
        case "L", "l":
            guard let x = sc.nextNumber(), let y = sc.nextNumber() else { return path }
            cur = (cmd == "l") ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
            path.addLine(to: cur)
            lastCtrl = nil
        case "H", "h":
            guard let x = sc.nextNumber() else { return path }
            cur = (cmd == "h") ? CGPoint(x: cur.x + x, y: cur.y) : CGPoint(x: x, y: cur.y)
            path.addLine(to: cur)
            lastCtrl = nil
        case "V", "v":
            guard let y = sc.nextNumber() else { return path }
            cur = (cmd == "v") ? CGPoint(x: cur.x, y: cur.y + y) : CGPoint(x: cur.x, y: y)
            path.addLine(to: cur)
            lastCtrl = nil
        case "C", "c":
            guard let x1 = sc.nextNumber(), let y1 = sc.nextNumber(),
                  let x2 = sc.nextNumber(), let y2 = sc.nextNumber(),
                  let x = sc.nextNumber(), let y = sc.nextNumber() else { return path }
            let rel = (cmd == "c")
            let c1 = rel ? CGPoint(x: cur.x + x1, y: cur.y + y1) : CGPoint(x: x1, y: y1)
            let c2 = rel ? CGPoint(x: cur.x + x2, y: cur.y + y2) : CGPoint(x: x2, y: y2)
            let p  = rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
            path.addCurve(to: p, control1: c1, control2: c2)
            lastCtrl = c2; cur = p
        case "S", "s":
            guard let x2 = sc.nextNumber(), let y2 = sc.nextNumber(),
                  let x = sc.nextNumber(), let y = sc.nextNumber() else { return path }
            let rel = (cmd == "s")
            let c1: CGPoint
            if let lc = lastCtrl, ["C", "c", "S", "s"].contains(lastCmd) {
                c1 = CGPoint(x: 2 * cur.x - lc.x, y: 2 * cur.y - lc.y)
            } else {
                c1 = cur
            }
            let c2 = rel ? CGPoint(x: cur.x + x2, y: cur.y + y2) : CGPoint(x: x2, y: y2)
            let p  = rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
            path.addCurve(to: p, control1: c1, control2: c2)
            lastCtrl = c2; cur = p
        case "Q", "q":
            guard let x1 = sc.nextNumber(), let y1 = sc.nextNumber(),
                  let x = sc.nextNumber(), let y = sc.nextNumber() else { return path }
            let rel = (cmd == "q")
            let c1 = rel ? CGPoint(x: cur.x + x1, y: cur.y + y1) : CGPoint(x: x1, y: y1)
            let p  = rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
            path.addQuadCurve(to: p, control: c1)
            lastCtrl = c1; cur = p
        case "T", "t":
            guard let x = sc.nextNumber(), let y = sc.nextNumber() else { return path }
            let rel = (cmd == "t")
            let c1: CGPoint
            if let lc = lastCtrl, ["Q", "q", "T", "t"].contains(lastCmd) {
                c1 = CGPoint(x: 2 * cur.x - lc.x, y: 2 * cur.y - lc.y)
            } else {
                c1 = cur
            }
            let p = rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
            path.addQuadCurve(to: p, control: c1)
            lastCtrl = c1; cur = p
        case "A", "a":
            guard let rx = sc.nextNumber(), let ry = sc.nextNumber(),
                  let rot = sc.nextNumber(),
                  let fA = sc.nextFlag(), let fS = sc.nextFlag(),
                  let x = sc.nextNumber(), let y = sc.nextNumber() else { return path }
            let p = (cmd == "a") ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
            appendSVGArc(to: path, from: cur, rx: rx, ry: ry, xAxisRotation: rot, largeArc: fA == 1, sweep: fS == 1, to: p)
            cur = p; lastCtrl = nil
        case "Z", "z":
            path.closeSubpath()
            cur = startPt
            lastCtrl = nil
            cmd = " "
        default:
            return path
        }
        lastCmd = cmd
    }
    return path
}

private func parseSVGTransform(_ raw: String?) -> CGAffineTransform {
    guard let raw, raw.hasPrefix("matrix("), let close = raw.lastIndex(of: ")") else { return .identity }
    let body = raw[raw.index(raw.startIndex, offsetBy: 7)..<close]
    let nums = body.replacingOccurrences(of: ",", with: " ").split(whereSeparator: { $0.isWhitespace }).compactMap { Double($0) }
    guard nums.count == 6 else { return .identity }
    return CGAffineTransform(a: CGFloat(nums[0]), b: CGFloat(nums[1]),
                             c: CGFloat(nums[2]), d: CGFloat(nums[3]),
                             tx: CGFloat(nums[4]), ty: CGFloat(nums[5]))
}

// MARK: - CoreGraphics Renderer
public enum WebUIRenderer {
    /// Draw the entire scene (or a filtered set of layer indices) in viewport CSS space.
    /// Caller applies CameraRig first, then WebUILayoutTransform.apply(to: ctx), or passes layout here.
    @discardableResult
    public static func drawScene(
        _ scene: WebUIScene,
        in ctx: CGContext,
        layout: WebUILayoutTransform? = nil,
        layerIndices: [Int]? = nil,
        drawBackground: Bool = true
    ) -> WebUIRenderReport {
        var report = WebUIRenderReport()
        ctx.saveGState()
        if let layout {
            layout.apply(to: ctx)
        }
        let viewportRect = CGRect(x: 0, y: 0, width: scene.width, height: scene.height)
        ctx.clip(to: viewportRect)
        if drawBackground, let bg = parseCSSColor(scene.background) {
            ctx.setFillColor(bg.cgColor)
            ctx.fill(viewportRect)
        }
        let indices = layerIndices ?? Array(0..<scene.layers.count)
        for idx in indices {
            guard idx >= 0 && idx < scene.layers.count else {
                report.unsupported.append(WebUIUnsupportedEntry(layerIndex: idx, ownerID: -1, kind: "missing", reason: "Layer index out of bounds"))
                continue
            }
            drawLayer(scene.layers[idx], index: idx, styles: scene.styles, in: ctx, report: &report)
        }
        ctx.restoreGState()
        return report
    }

    @discardableResult
    public static func drawComponent(
        _ componentID: Int,
        of scene: WebUIScene,
        in ctx: CGContext,
        layout: WebUILayoutTransform? = nil,
        drawBackground: Bool = false
    ) -> WebUIRenderReport {
        guard componentID >= 0 && componentID < scene.components.count else {
            var r = WebUIRenderReport()
            r.unsupported.append(WebUIUnsupportedEntry(layerIndex: -1, ownerID: componentID, kind: "component", reason: "Component ID out of bounds"))
            return r
        }
        return drawScene(scene, in: ctx, layout: layout, layerIndices: scene.components[componentID].parts, drawBackground: drawBackground)
    }

    private static func drawLayer(_ layer: WebUILayer, index: Int, styles: [WebUIStyle], in ctx: CGContext, report: inout WebUIRenderReport) {
        guard layer.style >= 0 && layer.style < styles.count else {
            report.unsupported.append(WebUIUnsupportedEntry(layerIndex: index, ownerID: layer.owner, kind: layer.kind, reason: "Invalid style index \(layer.style)"))
            return
        }
        let style = styles[layer.style]
        let rect = layer.cgRect
        guard rect.width > 0 && rect.height > 0 else { return }

        ctx.saveGState()
        if let clip = layer.clipRect {
            ctx.clip(to: clip)
        }
        if let op = style.opacity, op < 0.999 {
            ctx.setAlpha(CGFloat(max(0, min(1, op))))
        }

        switch layer.kind {
        case "box":
            if let bgImg = style.backgroundImage, !bgImg.isEmpty {
                report.unsupported.append(WebUIUnsupportedEntry(layerIndex: index, ownerID: layer.owner, kind: "box", reason: "CSS backgroundImage ('\(bgImg.prefix(40))') not yet implemented"))
            }
            drawBoxLayer(rect: rect, style: style, in: ctx)
            report.renderedLayers += 1

        case "text":
            drawTextLayer(text: layer.text ?? "", rect: rect, style: style, in: ctx)
            report.renderedLayers += 1

        case "svg":
            guard let shapes = layer.shapes, !shapes.isEmpty else {
                report.unsupported.append(WebUIUnsupportedEntry(layerIndex: index, ownerID: layer.owner, kind: "svg", reason: "SVG layer has no shapes"))
                ctx.restoreGState()
                return
            }
            drawSVGLayer(rect: rect, shapes: shapes, layerIndex: index, ownerID: layer.owner, in: ctx, report: &report)
            report.renderedLayers += 1

        case "asset":
            let kindName = layer.assetType ?? "unknown"
            report.unsupported.append(WebUIUnsupportedEntry(layerIndex: index, ownerID: layer.owner, kind: "asset", reason: "Media placeholder ('\(kindName)') requires external asset supply"))
            // Draw crisp neutral placeholder box (matching rebuild.html), never a full-page screenshot.
            let radii = parseBorderRadius(style.borderRadius, rect: rect)
            let p = makeRoundedRectPath(rect, radii: radii)
            ctx.addPath(p); ctx.setFillColor(rgba(230, 235, 240, 1)); ctx.fillPath()
            ctx.addPath(p); ctx.setStrokeColor(rgba(200, 208, 218, 1)); ctx.setLineWidth(1); ctx.strokePath()

        default:
            report.unsupported.append(WebUIUnsupportedEntry(layerIndex: index, ownerID: layer.owner, kind: layer.kind, reason: "Unsupported layer kind '\(layer.kind)'"))
        }

        ctx.restoreGState()
    }

    private static func drawBoxLayer(rect: CGRect, style: WebUIStyle, in ctx: CGContext) {
        let radii = parseBorderRadius(style.borderRadius, rect: rect)
        let path = makeRoundedRectPath(rect, radii: radii)
        let shadows = parseBoxShadows(style.boxShadow)

        // 1. Outer shadows
        for sh in shadows where !sh.inset {
            ctx.saveGState()
            // Top-left flipped CGContext: negate oy so positive CSS offset-y falls downward
            ctx.setShadow(offset: CGSize(width: sh.ox, height: -sh.oy), blur: sh.blur, color: sh.color.cgColor)
            let shadowRect = rect.insetBy(dx: -sh.spread, dy: -sh.spread)
            let shadowPath = makeRoundedRectPath(shadowRect, radii: parseBorderRadius(style.borderRadius, rect: shadowRect))
            ctx.addPath(shadowPath)
            ctx.setFillColor(parseCSSColor(style.backgroundColor)?.cgColor ?? sh.color.cgColor)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // 2. Background fill
        if let bg = parseCSSColor(style.backgroundColor), bg.isVisible {
            ctx.saveGState()
            ctx.addPath(path)
            ctx.setFillColor(bg.cgColor)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // 3. Inset shadows (commonly used by GitHub for hairline dividers like 0px -1px 0px 0px inset)
        for sh in shadows where sh.inset {
            ctx.saveGState()
            ctx.addPath(path)
            ctx.clip()
            if sh.blur == 0 && sh.spread == 0 {
                // Fast exact hairline inset shadow
                ctx.setFillColor(sh.color.cgColor)
                if sh.oy < 0 {
                    ctx.fill(CGRect(x: rect.minX, y: rect.maxY + sh.oy, width: rect.width, height: -sh.oy))
                } else if sh.oy > 0 {
                    ctx.fill(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: sh.oy))
                }
                if sh.ox < 0 {
                    ctx.fill(CGRect(x: rect.maxX + sh.ox, y: rect.minY, width: -sh.ox, height: rect.height))
                } else if sh.ox > 0 {
                    ctx.fill(CGRect(x: rect.minX, y: rect.minY, width: sh.ox, height: rect.height))
                }
            } else if sh.blur == 0 && sh.spread > 0 && sh.ox == 0 && sh.oy == 0 {
                let insetRect = rect.insetBy(dx: sh.spread / 2.0, dy: sh.spread / 2.0)
                ctx.addPath(makeRoundedRectPath(insetRect, radii: parseBorderRadius(style.borderRadius, rect: insetRect)))
                ctx.setStrokeColor(sh.color.cgColor)
                ctx.setLineWidth(sh.spread)
                ctx.strokePath()
            }
            ctx.restoreGState()
        }

        // 4. Borders (uniform fast path or per-side)
        let top = parseBorderSide(style.borderTop)
        let right = parseBorderSide(style.borderRight)
        let bottom = parseBorderSide(style.borderBottom)
        let left = parseBorderSide(style.borderLeft)

        if let t = top, let r = right, let b = bottom, let l = left,
           t.width == r.width && r.width == b.width && b.width == l.width &&
           t.color.r == r.color.r && t.color.g == r.color.g && t.color.b == r.color.b && t.color.a == r.color.a {
            let inset = t.width / 2.0
            let strokeRect = rect.insetBy(dx: inset, dy: inset)
            let innerRadii = CornerRadii(
                tl: max(0, radii.tl - inset), tr: max(0, radii.tr - inset),
                br: max(0, radii.br - inset), bl: max(0, radii.bl - inset)
            )
            ctx.saveGState()
            ctx.addPath(makeRoundedRectPath(strokeRect, radii: innerRadii))
            ctx.setStrokeColor(t.color.cgColor)
            ctx.setLineWidth(t.width)
            ctx.strokePath()
            ctx.restoreGState()
        } else {
            ctx.saveGState()
            if !radii.isZero { ctx.addPath(path); ctx.clip() }
            if let t = top {
                ctx.setFillColor(t.color.cgColor)
                ctx.fill(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: t.width))
            }
            if let b = bottom {
                ctx.setFillColor(b.color.cgColor)
                ctx.fill(CGRect(x: rect.minX, y: rect.maxY - b.width, width: rect.width, height: b.width))
            }
            if let l = left {
                ctx.setFillColor(l.color.cgColor)
                ctx.fill(CGRect(x: rect.minX, y: rect.minY, width: l.width, height: rect.height))
            }
            if let r = right {
                ctx.setFillColor(r.color.cgColor)
                ctx.fill(CGRect(x: rect.maxX - r.width, y: rect.minY, width: r.width, height: rect.height))
            }
            ctx.restoreGState()
        }
    }

    private static func mapFontWeight(_ raw: String?) -> NSFont.Weight {
        guard let raw else { return .regular }
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if s == "bold" { return .bold }
        if s == "normal" { return .regular }
        guard let n = Int(s) else { return .regular }
        switch n {
        case ..<250: return .ultraLight
        case 250..<350: return .light
        case 350..<450: return .regular
        case 450..<550: return .medium
        case 550..<650: return .semibold
        case 650..<750: return .bold
        case 750..<850: return .heavy
        default: return .black
        }
    }

    private static func drawTextLayer(text rawText: String, rect: CGRect, style: WebUIStyle, in ctx: CGContext) {
        guard !rawText.isEmpty, let col = parseCSSColor(style.color), col.isVisible else { return }
        var text = rawText
        switch style.textTransform?.lowercased() {
        case "uppercase": text = text.uppercased()
        case "lowercase": text = text.lowercased()
        case "capitalize": text = text.capitalized
        default: break
        }

        let fontSize = max(1, parsePX(style.fontSize, fallback: 14))
        let weight = mapFontWeight(style.fontWeight)
        let isMono = (style.fontFamily?.lowercased().contains("monospace") == true) ||
                     (style.fontFamily?.lowercased().contains("sfmono") == true) ||
                     (style.fontFamily?.lowercased().contains("menlo") == true)
        var nsFont = isMono
            ? NSFont.monospacedSystemFont(ofSize: fontSize, weight: weight)
            : NSFont.systemFont(ofSize: fontSize, weight: weight)
        if style.fontStyle?.lowercased() == "italic" {
            nsFont = NSFontManager.shared.convert(nsFont, toHaveTrait: .italicFontMask)
        }
        let ctFont = nsFont as CTFont

        var attrs: [NSAttributedString.Key: Any] = [
            .font: ctFont,
            .foregroundColor: col.cgColor
        ]
        if let ls = style.letterSpacing, ls != "normal" {
            let kern = parsePX(ls, fallback: 0)
            if abs(kern) > 0.001 { attrs[.kern] = kern }
        }
        if let td = style.textDecoration, td.contains("underline") {
            attrs[.underlineStyle] = NSUnderlineStyle.single.rawValue
        }

        var line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attrs))
        if style.textOverflow == "ellipsis" {
            let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
            if width > rect.width + 0.5 {
                let token = CTLineCreateWithAttributedString(NSAttributedString(string: "…", attributes: attrs))
                if let truncated = CTLineCreateTruncatedLine(line, Double(rect.width), .end, token) {
                    line = truncated
                }
            }
        }

        ctx.saveGState()
        if style.overflow == "hidden" {
            ctx.clip(to: rect)
        }
        var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
        _ = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)
        let baselineY = rect.minY + (rect.height - (ascent + descent)) / 2.0 + ascent
        ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        ctx.textPosition = CGPoint(x: rect.minX, y: baselineY)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private static func drawSVGLayer(rect: CGRect, shapes: [WebUISVGShape], layerIndex: Int, ownerID: Int,
                                     in ctx: CGContext, report: inout WebUIRenderReport) {
        ctx.saveGState()
        ctx.translateBy(x: rect.minX, y: rect.minY)
        for shape in shapes {
            let pathOpt: CGPath?
            switch shape.tag {
            case "path":
                pathOpt = shape.attrs["d"].map { parseSVGPath($0) }
            case "rect":
                let x = parsePX(shape.attrs["x"]), y = parsePX(shape.attrs["y"])
                let w = parsePX(shape.attrs["width"]), h = parsePX(shape.attrs["height"])
                let rx = parsePX(shape.attrs["rx"]), ry = parsePX(shape.attrs["ry"], fallback: rx)
                let r = CGRect(x: x, y: y, width: w, height: h)
                pathOpt = (rx > 0 || ry > 0)
                    ? CGPath(roundedRect: r, cornerWidth: min(rx, w / 2), cornerHeight: min(ry, h / 2), transform: nil)
                    : CGPath(rect: r, transform: nil)
            case "circle":
                let cx = parsePX(shape.attrs["cx"]), cy = parsePX(shape.attrs["cy"]), r = parsePX(shape.attrs["r"])
                pathOpt = CGPath(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2), transform: nil)
            case "ellipse":
                let cx = parsePX(shape.attrs["cx"]), cy = parsePX(shape.attrs["cy"])
                let rx = parsePX(shape.attrs["rx"]), ry = parsePX(shape.attrs["ry"])
                pathOpt = CGPath(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2), transform: nil)
            case "line":
                let mp = CGMutablePath()
                mp.move(to: CGPoint(x: parsePX(shape.attrs["x1"]), y: parsePX(shape.attrs["y1"])))
                mp.addLine(to: CGPoint(x: parsePX(shape.attrs["x2"]), y: parsePX(shape.attrs["y2"])))
                pathOpt = mp
            case "polyline", "polygon":
                let nums = (shape.attrs["points"] ?? "")
                    .replacingOccurrences(of: ",", with: " ")
                    .split(whereSeparator: { $0.isWhitespace })
                    .compactMap { Double($0) }
                let mp = CGMutablePath()
                var i = 0
                while i + 1 < nums.count {
                    let pt = CGPoint(x: nums[i], y: nums[i + 1])
                    if i == 0 { mp.move(to: pt) } else { mp.addLine(to: pt) }
                    i += 2
                }
                if shape.tag == "polygon" { mp.closeSubpath() }
                pathOpt = mp
            default:
                report.unsupported.append(WebUIUnsupportedEntry(layerIndex: layerIndex, ownerID: ownerID, kind: "svg", reason: "Unsupported SVG tag '\(shape.tag)'"))
                pathOpt = nil
            }
            guard let cgPath = pathOpt else { continue }

            ctx.saveGState()
            let t = parseSVGTransform(shape.attrs["transform"])
            ctx.concatenate(t)

            let baseOp = CGFloat(Double(shape.attrs["opacity"] ?? "1") ?? 1.0)
            if let fill = parseCSSColor(shape.attrs["fill"]), fill.isVisible {
                let fillOp = CGFloat(Double(shape.attrs["fill-opacity"] ?? "1") ?? 1.0) * baseOp
                ctx.saveGState()
                ctx.setAlpha(fillOp)
                ctx.addPath(cgPath)
                ctx.setFillColor(fill.cgColor)
                let evenOdd = shape.attrs["fill-rule"]?.lowercased() == "evenodd"
                ctx.fillPath(using: evenOdd ? .evenOdd : .winding)
                ctx.restoreGState()
            }
            if let stroke = parseCSSColor(shape.attrs["stroke"]), stroke.isVisible {
                let strokeOp = CGFloat(Double(shape.attrs["stroke-opacity"] ?? "1") ?? 1.0) * baseOp
                let lw = max(0.5, parsePX(shape.attrs["stroke-width"], fallback: 1.0))
                ctx.saveGState()
                ctx.setAlpha(strokeOp)
                ctx.addPath(cgPath)
                ctx.setStrokeColor(stroke.cgColor)
                ctx.setLineWidth(lw)
                switch shape.attrs["stroke-linecap"]?.lowercased() {
                case "round": ctx.setLineCap(.round)
                case "square": ctx.setLineCap(.square)
                default: ctx.setLineCap(.butt)
                }
                switch shape.attrs["stroke-linejoin"]?.lowercased() {
                case "round": ctx.setLineJoin(.round)
                case "bevel": ctx.setLineJoin(.bevel)
                default: ctx.setLineJoin(.miter)
                }
                ctx.strokePath()
                ctx.restoreGState()
            }
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }
}
