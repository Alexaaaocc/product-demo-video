import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

func savePNG(_ ctx: CGContext, to path: String) {
    try? FileManager.default.createDirectory(at: URL(fileURLWithPath: path).deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let img = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fatalError("Failed to create PNG destination at \(path)")
    }
    CGImageDestinationAddImage(dest, img, nil)
    guard CGImageDestinationFinalize(dest) else {
        fatalError("Failed to finalize PNG at \(path)")
    }
}

func makeTopLeftContext(width: Int, height: Int) -> CGContext {
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: demoColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: 1, y: -1)
    return ctx
}

@main
enum VerifyWebUI {
    static func main() throws {
        let args = CommandLine.arguments
        guard let jsonIdx = args.firstIndex(of: "--scene"), jsonIdx + 1 < args.count else {
            fatalError("Usage: verify_web_ui --scene <ui.json> --out <dir>")
        }
        let scenePath = args[jsonIdx + 1]
        let outDir = args.firstIndex(of: "--out").flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } ?? "output/web-ui-verify"

        let scene = try WebUIScene.load(from: scenePath)
        let layout = WebUILayoutTransform(scene: scene)
        print(String(format: "[Scene] %dx%d -> scale=%.4f offset=(%.2f, %.2f)",
                     Int(scene.width), Int(scene.height), layout.scale, layout.offsetX, layout.offsetY))

        // 1. Disambiguate Code button (#38 on desktop, #47 on mobile) from Code nav link (#17 / #13)
        let allCode = scene.findTargets(label: "Code")
        print("[Targets labeled 'Code'] count=\(allCode.count): " + allCode.map { "#\($0.id)(\($0.type))" }.joined(separator: ", "))
        let codeBtn = try scene.findSingleTarget(label: "Code", type: "button")
        guard let targetPt = codeBtn.targetPoint else { fatalError("Code button missing target point") }
        let mappedPt = layout.mapPoint(targetPt)
        print(String(format: "[Matched] button #%d box=%@ parts=%@ target=(%.2f, %.2f) -> canvas=(%.2f, %.2f)",
                     codeBtn.id, "\(codeBtn.box)", "\(codeBtn.parts)", targetPt.x, targetPt.y, mappedPt.x, mappedPt.y))

        // Assert desktop #38 exact coordinate mapping (~1231.77, 311.63)
        if Int(scene.width) == 1440 && Int(scene.height) == 960 {
            assert(codeBtn.id == 38, "Expected desktop Code button #38, got #\(codeBtn.id)")
            assert(abs(mappedPt.x - 1231.77) < 0.02 && abs(mappedPt.y - 311.63) < 0.02,
                   "Expected mapped center ~(1231.77, 311.63), got (\(mappedPt.x), \(mappedPt.y))")
        }

        // 2. Render isolated #38 button at 4x zoom for crisp visual inspection
        let pad: CGFloat = 24
        let zoom: CGFloat = 4
        let bRect = codeBtn.cgRect
        let bw = Int(ceil((bRect.width + pad * 2) * zoom))
        let bh = Int(ceil((bRect.height + pad * 2) * zoom))
        let btnCtx = makeTopLeftContext(width: bw, height: bh)
        btnCtx.setFillColor(rgba(255, 255, 255, 1))
        btnCtx.fill(CGRect(x: 0, y: 0, width: bw, height: bh))
        btnCtx.scaleBy(x: zoom, y: zoom)
        btnCtx.translateBy(x: -bRect.minX + pad, y: -bRect.minY + pad)
        let btnReport = WebUIRenderer.drawComponent(codeBtn.id, of: scene, in: btnCtx)
        btnReport.printSummary(prefix: "[Button #\(codeBtn.id)]")
        assert(btnReport.unsupported.isEmpty, "Button #\(codeBtn.id) should have 0 unsupported layers")
        savePNG(btnCtx, to: "\(outDir)/code_button_4x.png")

        // 3. Render full 1920x1080 scene with aspect-fit transform
        let fullCtx = makeTopLeftContext(width: 1920, height: 1080)
        fullCtx.setFillColor(rgba(245, 247, 250, 1))
        fullCtx.fill(CGRect(x: 0, y: 0, width: 1920, height: 1080))
        let fullReport = WebUIRenderer.drawScene(scene, in: fullCtx, layout: layout)
        fullReport.printSummary(prefix: "[Full Scene]")
        savePNG(fullCtx, to: "\(outDir)/full_1080p.png")

        // 4. Mutate ONLY button #38 text ("Code" -> "TEST") and verify other layers stay untouched
        var edited = scene
        guard let editedLayerIdx = edited.setComponentText(componentID: codeBtn.id, matching: "Code", to: "TEST") else {
            fatalError("Failed to find 'Code' text layer in button #\(codeBtn.id)")
        }
        var changedLayers = 0
        for i in 0..<scene.layers.count {
            if scene.layers[i].text != edited.layers[i].text {
                changedLayers += 1
                assert(i == editedLayerIdx, "Unexpected layer #\(i) mutated!")
            }
        }
        assert(changedLayers == 1, "Expected exactly 1 mutated layer, got \(changedLayers)")
        // Ensure nav link 'Code' is untouched
        let navLinks = edited.findTargets(label: "Code", type: "link")
        assert(!navLinks.isEmpty, "Nav link 'Code' must remain unchanged!")
        print("[Edit Check] Mutated only layer #\(editedLayerIdx) ('Code' -> 'TEST'); nav link #\(navLinks[0].id) intact.")

        let editCtx = makeTopLeftContext(width: 1920, height: 1080)
        editCtx.setFillColor(rgba(245, 247, 250, 1))
        editCtx.fill(CGRect(x: 0, y: 0, width: 1920, height: 1080))
        _ = WebUIRenderer.drawScene(edited, in: editCtx, layout: layout)
        savePNG(editCtx, to: "\(outDir)/full_1080p_TEST.png")

        let editBtnCtx = makeTopLeftContext(width: bw, height: bh)
        editBtnCtx.setFillColor(rgba(255, 255, 255, 1))
        editBtnCtx.fill(CGRect(x: 0, y: 0, width: bw, height: bh))
        editBtnCtx.scaleBy(x: zoom, y: zoom)
        editBtnCtx.translateBy(x: -bRect.minX + pad, y: -bRect.minY + pad)
        _ = WebUIRenderer.drawComponent(codeBtn.id, of: edited, in: editBtnCtx)
        savePNG(editBtnCtx, to: "\(outDir)/code_button_TEST_4x.png")

        print("[PASS] Static render, coordinate transform, and label edit verified -> \(outDir)")
    }
}
