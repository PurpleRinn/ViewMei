import AppKit

// The leftmost 431 units of the wordmark form the standalone book symbol.
let svg = try String(contentsOfFile: "assets/ViewMei.svg", encoding: .utf8)
let light = NSImage(data: Data(svg.utf8))!
let dark = NSImage(data: Data(svg.replacingOccurrences(of: "#202329", with: "#ffffff").utf8))!

func render(_ name: String, width: Int, height: Int, draw: (NSRect) -> Void) throws {
  let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
  draw(NSRect(x: 0, y: 0, width: width, height: height))
  NSGraphicsContext.restoreGraphicsState()
  try bitmap.representation(using: .png, properties: [:])!.write(
    to: URL(fileURLWithPath: "build/\(name).png"))
}

try render("wordmark-light", width: 786, height: 189) { light.draw(in: $0) }
try render("wordmark-dark", width: 786, height: 189) { dark.draw(in: $0) }
try render("icon", width: 1024, height: 1024) { bounds in
  let tile = NSBezierPath(roundedRect: bounds.insetBy(dx: 87, dy: 87), xRadius: 190, yRadius: 190)
  NSColor(srgbRed: 32/255, green: 35/255, blue: 41/255, alpha: 1).setFill()
  tile.fill()
  let symbol = NSRect(x: 0, y: 0, width: 431, height: 378)
  light.draw(in: NSRect(x: 202, y: 240, width: 620, height: 544),
             from: symbol, operation: .sourceOver, fraction: 1)
}
