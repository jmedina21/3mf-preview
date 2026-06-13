import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Renders the 1024x1024 master app icon: a 3D-printed cube (orange filament with
// visible layer lines) on a rounded-rect indigo gradient — "preview of a 3D print".

let S = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
guard let ctx = CGContext(data: nil, width: S, height: S, bitsPerComponent: 8,
                          bytesPerRow: 0, space: cs,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
    fatalError("ctx")
}

func col(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [CGFloat(r/255), CGFloat(g/255), CGFloat(b/255), CGFloat(a)])!
}
// Work in screen coordinates (y down); convert to CG (y up) on the way into paths.
func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: CGFloat(S) - y) }
func lerp(_ a: CGPoint, _ b: CGPoint, _ f: CGFloat) -> CGPoint {
    CGPoint(x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f)
}

// ---- Rounded-rect body with indigo gradient -------------------------------
let pad: CGFloat = 100
let body = CGRect(x: pad, y: pad, width: CGFloat(S) - 2*pad, height: CGFloat(S) - 2*pad)
let bodyPath = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.addPath(bodyPath); ctx.clip()
let bg = CGGradient(colorsSpace: cs,
                    colors: [col(108, 120, 246), col(63, 76, 200)] as CFArray,
                    locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: CGFloat(S)), end: CGPoint(x: 0, y: 0), options: [])
// Soft top highlight that fades smoothly to nothing (no hard seam).
let gloss = CGGradient(colorsSpace: cs,
                       colors: [col(255, 255, 255, 0.12), col(255, 255, 255, 0)] as CFArray,
                       locations: [0, 1])!
ctx.drawLinearGradient(gloss, start: CGPoint(x: 0, y: CGFloat(S) - pad),
                       end: CGPoint(x: 0, y: CGFloat(S) - pad - 460), options: [])
ctx.restoreGState()

// ---- Isometric cube geometry (screen coords) ------------------------------
let cx: CGFloat = 512
let w: CGFloat = 220          // half width of the top diamond
let t: CGFloat = 110          // top diamond vertical half (2:1 iso)
let d: CGFloat = 230          // side depth
let topY: CGFloat = 322

let T  = P(cx,     topY)            // top vertex
let R  = P(cx + w, topY + t)        // right
let L  = P(cx - w, topY + t)        // left
let M  = P(cx,     topY + 2*t)      // center (bottom of top face)
let L2 = P(cx - w, topY + t + d)    // left, lower
let R2 = P(cx + w, topY + t + d)    // right, lower
let B  = P(cx,     topY + 2*t + d)  // bottom vertex

func face(_ pts: [CGPoint]) -> CGPath {
    let p = CGMutablePath(); p.addLines(between: pts); p.closeSubpath(); return p
}
let topFace   = face([T, R, M, L])
let leftFace  = face([L, M, B, L2])
let rightFace = face([R, M, B, R2])

// Drop shadow for the whole cube.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -26), blur: 44, color: col(20, 20, 60, 0.45))
ctx.beginTransparencyLayer(auxiliaryInfo: nil)
ctx.addPath(topFace);   ctx.setFillColor(col(255, 200, 150)); ctx.fillPath()
ctx.addPath(leftFace);  ctx.setFillColor(col(238, 140, 64));  ctx.fillPath()
ctx.addPath(rightFace); ctx.setFillColor(col(214, 108, 38));  ctx.fillPath()
ctx.endTransparencyLayer()
ctx.restoreGState()

// ---- Layer lines on the two side faces ------------------------------------
func layerLines(face facePath: CGPath, topA: CGPoint, topB: CGPoint,
                botA: CGPoint, botB: CGPoint, color: CGColor) {
    ctx.saveGState()
    ctx.addPath(facePath); ctx.clip()
    ctx.setStrokeColor(color)
    ctx.setLineWidth(4)
    let n = 11
    for i in 1..<n {
        let f = CGFloat(i) / CGFloat(n)
        ctx.move(to: lerp(topA, botA, f))
        ctx.addLine(to: lerp(topB, botB, f))
    }
    ctx.strokePath()
    ctx.restoreGState()
}
// Left face: top edge L->M, bottom edge L2->B.
layerLines(face: leftFace, topA: L, topB: M, botA: L2, botB: B, color: col(150, 70, 20, 0.30))
// Right face: top edge R->M, bottom edge R2->B.
layerLines(face: rightFace, topA: R, topB: M, botA: R2, botB: B, color: col(120, 52, 14, 0.34))

// ---- Crisp edges -----------------------------------------------------------
ctx.setLineWidth(5)
ctx.setStrokeColor(col(140, 66, 20, 0.55))
for f in [topFace, leftFace, rightFace] { ctx.addPath(f); ctx.strokePath() }

// ---- Write PNG -------------------------------------------------------------
let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon-1024.png")
guard let image = ctx.makeImage(),
      let dst = CGImageDestinationCreateWithURL(out as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("encode")
}
CGImageDestinationAddImage(dst, image, nil)
CGImageDestinationFinalize(dst)
print("wrote \(out.path)")
