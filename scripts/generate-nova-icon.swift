import AppKit
import Foundation

let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "NovaAI/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
let size = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()
guard let context = NSGraphicsContext.current?.cgContext else { fatalError("No graphics context") }
let rounded = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: size, height: size), xRadius: 220, yRadius: 220)
context.saveGState()
rounded.addClip()
let colors = [NSColor(calibratedRed: 0.015, green: 0.04, blue: 0.20, alpha: 1).cgColor,
              NSColor(calibratedRed: 0.02, green: 0.28, blue: 0.78, alpha: 1).cgColor,
              NSColor(calibratedRed: 0.34, green: 0.04, blue: 0.72, alpha: 1).cgColor] as CFArray
let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.52, 1])!
context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: size, y: size), options: [])
context.setStrokeColor(NSColor(calibratedRed: 0.35, green: 0.85, blue: 1, alpha: 0.7).cgColor)
context.setLineWidth(18)
context.strokeEllipse(in: CGRect(x: 85, y: 85, width: 854, height: 854))
context.setStrokeColor(NSColor(calibratedRed: 0.72, green: 0.42, blue: 1, alpha: 0.8).cgColor)
context.setLineWidth(8)
context.strokeEllipse(in: CGRect(x: 145, y: 145, width: 734, height: 734))
context.restoreGState()
let font = NSFont(name: "AvenirNext-DemiBold", size: 650) ?? NSFont.systemFont(ofSize: 650, weight: .bold)
let text = NSString(string: "N")
let textSize = text.size(withAttributes: [.font: font])
let rect = CGRect(x: (CGFloat(size) - textSize.width) / 2 - 10, y: (CGFloat(size) - textSize.height) / 2 - 35, width: textSize.width + 20, height: textSize.height + 40)
text.draw(in: rect, withAttributes: [.font: font, .foregroundColor: NSColor.white])
for (x, y, r) in [(205.0, 790.0, 18.0), (820.0, 760.0, 14.0), (790.0, 245.0, 12.0), (220.0, 260.0, 10.0)] {
    let star = NSBezierPath()
    star.move(to: NSPoint(x: x-r, y: y)); star.line(to: NSPoint(x: x+r, y: y))
    star.move(to: NSPoint(x: x, y: y-r)); star.line(to: NSPoint(x: x, y: y+r))
    star.lineWidth = 8
    NSColor.white.setStroke()
    star.stroke()
}
image.unlockFocus()
guard let tiff = image.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiff),
      let png = bitmap.representation(using: .png, properties: [:]) else { fatalError("Could not encode icon") }
let url = URL(fileURLWithPath: output)
try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
try png.write(to: url)
print("Created Nova AI app icon at \(output)")
