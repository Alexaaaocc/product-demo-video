import Foundation
import CoreGraphics
import ImageIO

// Pass --image screenshot.png --point 0.75 0.42. Preserve the full viewport.
@main
enum Overlay {
    static func main() {
        let args = CommandLine.arguments
        var path = "assets/desk_before.jpg"
        var x = 0.79, y = 0.48
        if let i = args.firstIndex(of: "--image") {
            guard i+1 < args.count else { fatalError("Expected --image FILE") }
            path = args[i+1]
        }
        if let i = args.firstIndex(of: "--point") {
            guard i+2 < args.count, let a = Double(args[i+1]), let b = Double(args[i+2]),
                  (0...1).contains(a), (0...1).contains(b) else { fatalError("Expected --point X Y in 0...1") }
            x = a; y = b
        }
        guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("Cannot read screenshot") }
        let fit = min(1750 / Double(image.width), 972 / Double(image.height))
        let w = fit * Double(image.width), h = fit * Double(image.height)
        let rect = CGRect(x: (1920-w)/2, y: (1080-h)/2, width: w, height: h)
        let target = CGPoint(x: rect.minX + x*w, y: rect.minY + y*h)
        let click = 1.32
        let timeline = BeatTimeline(duration: 3.22, fps: 60, beats: [
            Beat("Focus", 0, click), Beat("Inspect", click, 2.36), Beat("Return", 2.36, 3.2)
        ])
        DemoRenderer.run(title: "09_screenshot_overlay", timeline: timeline,
                         outMP4: "output/overlay.mp4", outGIF: "output/overlay.gif",
                         foleyEvents: [.click(click)]) { ctx, t in
            let u = easeInOutCubic(prog(t, 0.18, click-0.06))
            let pos = quadBezier(CGPoint(x: 915,y: 725), CGPoint(x: 1000,y: 465), target, u)
            let z = 1 + 0.53 * u * (1-easeInOutCubic(prog(t, 2.36, 3.15)))
            let tx = min(0, max(1920*(1-z), 960-pos.x*z))
            let ty = min(0, max(1080*(1-z), 540-pos.y*z))
            ctx.setFillColor(rgba(20,24,37,1))
            ctx.fill(CGRect(x: 0, y: 0, width: 1920, height: 1080))
            ctx.saveGState()
            ctx.translateBy(x: tx, y: ty)
            ctx.scaleBy(x: z, y: z)
            drawAspectFillImage(ctx, image, in: rect, radius: 18)
            ctx.restoreGState()
            drawCursor(ctx, at: CGPoint(x: pos.x*z+tx,y: pos.y*z+ty),
                       dip: clickDip(t,click), clickTimes: [click], t: t)
        }
    }
}
