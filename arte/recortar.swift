// Cuts the animal out of its photo with Apple's Vision (local, free): swift arte/recortar.swift in out.png [height]
import AppKit
import Vision
import CoreImage
let a = CommandLine.arguments
let ci = CIImage(contentsOf: URL(fileURLWithPath: a[1]))!
let ctx = CIContext()
let cg = ctx.createCGImage(ci, from: ci.extent)!
let h = VNImageRequestHandler(cgImage: cg)
let r = VNGenerateForegroundInstanceMaskRequest()
try! h.perform([r])
let o = r.results!.first!
let mask = CIImage(cvPixelBuffer: try! o.generateScaledMaskForImage(forInstances: o.allInstances, from: h))
let w = cg.width, al = cg.height
func bytes(_ i: CIImage) -> [UInt8] {
    var b = [UInt8](repeating: 0, count: w * al * 4)
    ctx.render(i, toBitmap: &b, rowBytes: w * 4, bounds: ci.extent, format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
    return b
}
var p = bytes(ci), m = [UInt8](repeating: 0, count: w * al * 4)
ctx.render(mask, toBitmap: &m, rowBytes: w * 4, bounds: ci.extent, format: .RGBA8, colorSpace: nil)
// Background colour from the corners, then removed from the soft edge so no halo shows on black.
var f = [0.0, 0.0, 0.0]
for (x, y) in [(4, 4), (w - 5, 4), (4, al - 5), (w - 5, al - 5)] { for c in 0..<3 { f[c] += Double(p[(y * w + x) * 4 + c]) / 4 } }
var x0 = w, x1 = 0, y0 = al, y1 = 0
for y in 0..<al { for x in 0..<w {
    let i = (y * w + x) * 4
    let t = min(1, max(0, (Double(m[i]) / 255 - 0.35) / 0.6))
    for c in 0..<3 {
        let v = min(255, max(0, (Double(p[i + c]) - (1 - t) * f[c]) / max(t, 0.05)))
        p[i + c] = UInt8(v * t)
    }
    p[i + 3] = UInt8(t * 255)
    if t > 0.1 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) }
} }
let prov = CGDataProvider(data: Data(p) as CFData)!
let img = CGImage(width: w, height: al, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: prov, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    .cropping(to: CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1))!
let alto = a.count > 3 ? Int(a[3])! : img.height, ancho = img.width * alto / img.height
let c = CGContext(data: nil, width: ancho, height: alto, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
c.interpolationQuality = .high; c.draw(img, in: CGRect(x: 0, y: 0, width: ancho, height: alto))
try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
print(a[2].split(separator: "/").last!, ancho, alto)
