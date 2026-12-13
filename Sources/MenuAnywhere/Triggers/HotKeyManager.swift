import AppKit
import Carbon

final class HotKeyManager {
    private let signature: OSType = 0x4D4E5957
    private var handler: EventHandlerRef?
    private var registrations: [UInt32: (EventHotKeyRef, RecordedShortcut)] = [:]
    var onTrigger: ((PopupKind) -> Void)?

    init() {
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let context else { return OSStatus(eventNotHandledErr) }
            let manager = Unmanaged<HotKeyManager>.fromOpaque(context).takeUnretainedValue()
            var identifier = EventHotKeyID()
            let result = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                           EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size,
                                           nil, &identifier)
            guard result == noErr, identifier.signature == manager.signature else {
                return OSStatus(eventNotHandledErr)
            }
            manager.onTrigger?(identifier.id == 1 ? .frontmost : .allApps)
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    @discardableResult
    func set(_ shortcut: RecordedShortcut?, for kind: PopupKind) -> Bool {
        let id: UInt32 = kind == .frontmost ? 1 : 2
        let old = registrations[id]
        if let shortcut, shortcut.matches(old?.1) { return true }
        if let old { UnregisterEventHotKey(old.0) }
        registrations[id] = nil
        guard let shortcut else { return true }
        if let ref = register(shortcut, id: id) {
            registrations[id] = (ref, shortcut)
            return true
        }
        if let old, let restored = register(old.1, id: id) { registrations[id] = (restored, old.1) }
        return false
    }

    private func register(_ shortcut: RecordedShortcut, id: UInt32) -> EventHotKeyRef? {
        guard handler != nil else { return nil }
        let flags = shortcut.flags
        var carbon: UInt32 = 0
        if flags.contains(.command) { carbon |= UInt32(cmdKey) }
        if flags.contains(.shift) { carbon |= UInt32(shiftKey) }
        if flags.contains(.control) { carbon |= UInt32(controlKey) }
        if flags.contains(.option) { carbon |= UInt32(optionKey) }
        var ref: EventHotKeyRef?
        let result = RegisterEventHotKey(shortcut.keyCode, carbon,
                                         EventHotKeyID(signature: signature, id: id),
                                         GetApplicationEventTarget(), 0, &ref)
        return result == noErr ? ref : nil
    }

    deinit {
        for (ref, _) in registrations.values { UnregisterEventHotKey(ref) }
        if let handler { RemoveEventHandler(handler) }
    }
}
