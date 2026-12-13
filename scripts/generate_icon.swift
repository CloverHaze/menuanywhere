import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let iconTypes = [
    16: ["icp4", "ic11"], 32: ["icp5", "ic12"], 128: ["ic07", "ic13"],
    256: ["ic08", "ic14"], 512: ["ic09", "ic10"]
]
var chunks = Data()

func appendLength(_ value: Int, to data: inout Data) {
    var length = UInt32(value).bigEndian
    withUnsafeBytes(of: &length) { data.append(contentsOf: $0) }
}
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let side = points * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
                                      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                      bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        context.cgContext.scaleBy(x: CGFloat(side) / 128, y: CGFloat(side) / 128)
        let tile = NSBezierPath(roundedRect: NSRect(x: 10, y: 11, width: 108, height: 108), xRadius: 26, yRadius: 26)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.46)
        shadow.shadowOffset = NSSize(width: 0, height: -3)
        shadow.shadowBlurRadius = 7
        shadow.set()
        NSColor(calibratedRed: 0.09, green: 0.13, blue: 0.21, alpha: 1).setFill()
        tile.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting: NSColor(calibratedRed: 0.23, green: 0.30, blue: 0.44, alpha: 1),
                   ending: NSColor(calibratedRed: 0.06, green: 0.09, blue: 0.16, alpha: 1))?.draw(in: tile, angle: -65)
        let window = NSBezierPath(roundedRect: NSRect(x: 32, y: 35, width: 64, height: 61), xRadius: 10, yRadius: 10)
        NSGraphicsContext.saveGraphicsState()
        window.addClip()
        NSColor(calibratedRed: 0.23, green: 0.57, blue: 1, alpha: 1).setFill()
        NSBezierPath(rect: NSRect(x: 32, y: 79, width: 64, height: 17)).fill()
        NSGraphicsContext.restoreGraphicsState()
        NSColor.white.setStroke()
        window.lineWidth = 4
        window.stroke()
        // A small pointer in the window identifies the cursor-driven utility.
        let cursor = NSBezierPath()
        cursor.move(to: NSPoint(x: 55, y: 72))
        cursor.line(to: NSPoint(x: 55, y: 49))
        cursor.line(to: NSPoint(x: 62, y: 55))
        cursor.line(to: NSPoint(x: 67, y: 48))
        cursor.line(to: NSPoint(x: 71, y: 51))
        cursor.line(to: NSPoint(x: 66, y: 58))
        cursor.line(to: NSPoint(x: 76, y: 59))
        cursor.close()
        NSColor.white.setFill()
        cursor.fill()
        context.cgContext.flush()
        NSGraphicsContext.restoreGraphicsState()
        let png = bitmap.representation(using: .png, properties: [:])!
        chunks.append(contentsOf: iconTypes[points]![scale - 1].utf8)
        appendLength(png.count + 8, to: &chunks)
        chunks.append(png)
    }
}

// Each PNG is a standard ICNS element with a four-byte type and big-endian length.
var icon = Data("icns".utf8)
appendLength(chunks.count + 8, to: &icon)
icon.append(chunks)
try icon.write(to: output, options: .atomic)
