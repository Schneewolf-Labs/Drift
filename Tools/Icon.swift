import AppKit

let space = CGColorSpaceCreateDeviceRGB()
let ctx = CGContext(
  data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: space,
  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func color(_ hex: Int) -> CGColor {
  CGColor(
    red: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) % 256) / 255,
    blue: CGFloat(hex % 256) / 255, alpha: 1)
}
ctx.drawLinearGradient(
  CGGradient(
    colorsSpace: space, colors: [color(0x101633), color(0x655580), color(0xf09982)] as CFArray,
    locations: [0, 0.58, 1])!, start: CGPoint(x: 0, y: 1024), end: CGPoint(x: 0, y: 238),
  options: [.drawsAfterEndLocation])
ctx.setFillColor(color(0xffdfac))
ctx.fillEllipse(in: CGRect(x: 269, y: 302, width: 486, height: 486))
for (i, c) in [0x574877, 0x2c2a52, 0x111632].enumerated() {
  ctx.setFillColor(color(c))
  ctx.beginPath()
  ctx.move(to: .zero)
  for x in 0...1024 {
    let angle = Double(x) / 158 + Double(i) * 2
    ctx.addLine(to: CGPoint(x: Double(x), y: 400 - Double(i) * 71 + sin(angle) * 71))
  }
  ctx.addLine(to: CGPoint(x: 1024, y: 0))
  ctx.fillPath()
}
try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
  .write(to: URL(fileURLWithPath: "Drift/Assets.xcassets/AppIcon.appiconset/Icon.png"))
