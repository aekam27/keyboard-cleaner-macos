import AppKit

guard CommandLine.arguments.count == 2 else {
    fatalError("Usage: swift make_icon.swift output.png")
}

let size = NSSize(width: 1024, height: 1024)
guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(size.width),
    pixelsHigh: Int(size.height),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fatalError("Could not create icon canvas")
}

bitmap.size = size
NSGraphicsContext.saveGraphicsState()
guard let graphics = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fatalError("Could not create graphics context")
}
NSGraphicsContext.current = graphics
let context = graphics.cgContext

let iconRect = NSRect(x: 28, y: 28, width: 968, height: 968)
let iconPath = NSBezierPath(roundedRect: iconRect, xRadius: 215, yRadius: 215)
iconPath.addClip()

let gradient = NSGradient(colors: [
    NSColor(red: 0.10, green: 0.36, blue: 0.48, alpha: 1),
    NSColor(red: 0.025, green: 0.065, blue: 0.12, alpha: 1)
])!
gradient.draw(in: iconRect, angle: -52)

NSColor.white.withAlphaComponent(0.10).setFill()
NSBezierPath(ovalIn: NSRect(x: 470, y: 400, width: 720, height: 720)).fill()

let keyboardRect = NSRect(x: 158, y: 258, width: 708, height: 444)
NSColor.black.withAlphaComponent(0.22).setFill()
NSBezierPath(roundedRect: keyboardRect.offsetBy(dx: 0, dy: -22), xRadius: 84, yRadius: 84).fill()

NSColor(red: 0.91, green: 0.99, blue: 1, alpha: 1).setFill()
NSBezierPath(roundedRect: keyboardRect, xRadius: 84, yRadius: 84).fill()

let keyColor = NSColor(red: 0.045, green: 0.19, blue: 0.25, alpha: 0.92)
keyColor.setFill()

func drawKey(x: CGFloat, y: CGFloat, width: CGFloat = 67, height: CGFloat = 62) {
    NSBezierPath(roundedRect: NSRect(x: x, y: y, width: width, height: height), xRadius: 15, yRadius: 15).fill()
}

for row in 0..<3 {
    let xOffset: CGFloat = row == 1 ? 28 : (row == 2 ? 54 : 0)
    let count = row == 0 ? 7 : 6
    for column in 0..<count {
        drawKey(
            x: 214 + xOffset + CGFloat(column) * 82,
            y: 553 - CGFloat(row) * 82
        )
    }
}

drawKey(x: 304, y: 305, width: 418, height: 62)

let clothShadow = NSBezierPath()
clothShadow.move(to: NSPoint(x: 592, y: 762))
clothShadow.curve(to: NSPoint(x: 834, y: 830), controlPoint1: NSPoint(x: 672, y: 826), controlPoint2: NSPoint(x: 760, y: 850))
clothShadow.curve(to: NSPoint(x: 872, y: 644), controlPoint1: NSPoint(x: 878, y: 786), controlPoint2: NSPoint(x: 890, y: 706))
clothShadow.curve(to: NSPoint(x: 654, y: 580), controlPoint1: NSPoint(x: 802, y: 624), controlPoint2: NSPoint(x: 722, y: 598))
clothShadow.close()
NSColor.black.withAlphaComponent(0.20).setFill()
clothShadow.transform(using: AffineTransform(translationByX: 0, byY: -15))
clothShadow.fill()

let cloth = NSBezierPath()
cloth.move(to: NSPoint(x: 592, y: 762))
cloth.curve(to: NSPoint(x: 834, y: 830), controlPoint1: NSPoint(x: 672, y: 826), controlPoint2: NSPoint(x: 760, y: 850))
cloth.curve(to: NSPoint(x: 872, y: 644), controlPoint1: NSPoint(x: 878, y: 786), controlPoint2: NSPoint(x: 890, y: 706))
cloth.curve(to: NSPoint(x: 654, y: 580), controlPoint1: NSPoint(x: 802, y: 624), controlPoint2: NSPoint(x: 722, y: 598))
cloth.close()
NSColor(red: 0.46, green: 0.90, blue: 0.87, alpha: 1).setFill()
cloth.fill()

let fold = NSBezierPath()
fold.move(to: NSPoint(x: 592, y: 762))
fold.curve(to: NSPoint(x: 704, y: 694), controlPoint1: NSPoint(x: 632, y: 752), controlPoint2: NSPoint(x: 674, y: 727))
fold.line(to: NSPoint(x: 654, y: 580))
fold.close()
NSColor(red: 0.22, green: 0.66, blue: 0.68, alpha: 1).setFill()
fold.fill()

NSColor.white.withAlphaComponent(0.28).setStroke()
cloth.lineWidth = 3
cloth.stroke()

NSColor.white.withAlphaComponent(0.22).setStroke()
iconPath.lineWidth = 4
iconPath.stroke()

context.flush()
NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Could not encode icon")
}
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
