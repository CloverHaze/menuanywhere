import AppKit

enum StatusIcon {
    static let template: NSImage = {
        let image = NSImage(size: NSSize(width: 17, height: 15), flipped: false) { _ in
            NSColor.black.set()
            let outline = NSBezierPath(roundedRect: NSRect(x: 1.5, y: 1.5, width: 14, height: 12),
                                       xRadius: 2.5, yRadius: 2.5)
            outline.lineWidth = 1.35
            outline.stroke()
            outline.addClip()
            NSBezierPath(rect: NSRect(x: 1.5, y: 10, width: 14, height: 3.5)).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = AppInfo.name
        return image
    }()
}
