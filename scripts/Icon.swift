import AppKit

let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
let blue = NSBezierPath(
  roundedRect: NSRect(x: 87, y: 87, width: 850, height: 850), xRadius: 190, yRadius: 190)
NSGradient(
  starting: NSColor(srgbRed: 0.21, green: 0.63, blue: 1, alpha: 1),
  ending: NSColor(srgbRed: 0.11, green: 0.25, blue: 0.75, alpha: 1))!.draw(in: blue, angle: -78)
let paper = NSBezierPath(
  roundedRect: NSRect(x: 246, y: 185, width: 532, height: 654), xRadius: 70, yRadius: 70)
NSGradient(starting: .white, ending: NSColor(srgbRed: 0.85, green: 0.93, blue: 1, alpha: 1))!.draw(
  in: paper, angle: -90)
NSColor(srgbRed: 0.10, green: 0.32, blue: 0.79, alpha: 1).setStroke()
let ink = NSBezierPath()
ink.lineCapStyle = .round
ink.lineJoinStyle = .round
ink.lineWidth = 54
ink.move(to: .init(x: 348, y: 482))
ink.line(to: .init(x: 348, y: 699))
ink.line(to: .init(x: 512, y: 537))
ink.line(to: .init(x: 676, y: 699))
ink.line(to: .init(x: 676, y: 482))
ink.move(to: .init(x: 348, y: 338))
ink.line(to: .init(x: 676, y: 338))
ink.stroke()
image.unlockFocus()
try NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(using: .png, properties: [:])!
  .write(to: URL(fileURLWithPath: "build/icon.png"))
