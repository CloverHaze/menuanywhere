import AppKit
import CoreGraphics

final class EventTap {
    private var port: CFMachPort?
    private var source: CFRunLoopSource?
    private var swallowedDown = false
    var match: ((NSEvent.ModifierFlags) -> PopupKind?)?
    var onTrigger: ((PopupKind) -> Void)?

    @discardableResult
    func start() -> Bool {
        guard port == nil else { return true }
        let mask = (CGEventMask(1) << CGEventType.rightMouseDown.rawValue)
            | (CGEventMask(1) << CGEventType.rightMouseUp.rawValue)
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
            callback: { _, type, event, context in
                guard let context else { return Unmanaged.passUnretained(event) }
                let tap = Unmanaged<EventTap>.fromOpaque(context).takeUnretainedValue()
                return tap.handle(type, event: event) ? nil : Unmanaged.passUnretained(event)
            }, userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        self.port = port
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, CFRunLoopMode(rawValue: RunLoop.Mode.eventTracking.rawValue as CFString))
        CGEvent.tapEnable(tap: port, enable: true)
        return true
    }

    func stop() {
        if let port {
            CGEvent.tapEnable(tap: port, enable: false)
            CFMachPortInvalidate(port)
        }
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, CFRunLoopMode(rawValue: RunLoop.Mode.eventTracking.rawValue as CFString))
        }
        port = nil
        source = nil
        swallowedDown = false
    }

    private func handle(_ type: CGEventType, event: CGEvent) -> Bool {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let port { CGEvent.tapEnable(tap: port, enable: true) }
            return false
        case .rightMouseDown:
            let flags = NSEvent.ModifierFlags(rawValue: UInt(event.flags.rawValue))
            guard let kind = match?(flags) else {
                swallowedDown = false
                return false
            }
            swallowedDown = true
            onMenuRunLoop { [weak self] in self?.onTrigger?(kind) }
            return true
        case .rightMouseUp:
            defer { swallowedDown = false }
            return swallowedDown
        default:
            return false
        }
    }

    deinit { stop() }
}
