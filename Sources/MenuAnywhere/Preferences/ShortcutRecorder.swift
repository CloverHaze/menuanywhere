import AppKit
import Carbon

final class ShortcutRecorder: NSView {
    private let display = NSTextField(labelWithString: "")
    private lazy var toggle = PreferenceButton("+") { [weak self] _ in
        guard let self else { return }
        if self.isRecording { self.cancel() }
        else { self.window?.makeFirstResponder(self) }
    }
    private lazy var clear = PreferenceButton("×") { [weak self] _ in self?.save(nil) }
    private let validate: (RecordedShortcut?) -> String?
    private let setRecording: (Bool) -> Void
    private var shortcut: RecordedShortcut?
    private var isRecording = false

    init(label: String, shortcut: RecordedShortcut?, validate: @escaping (RecordedShortcut?) -> String?,
         setRecording: @escaping (Bool) -> Void) {
        self.shortcut = shortcut
        self.validate = validate
        self.setRecording = setRecording
        super.init(frame: .zero)
        setAccessibilityLabel(label)
        toggle.setAccessibilityLabel("Record shortcut")
        clear.setAccessibilityLabel("Clear shortcut")
        [toggle, clear].forEach { $0.controlSize = .small }
        display.alignment = .center
        let stack = NSStackView(views: [display, toggle, clear])
        stack.spacing = 3
        stack.alignment = .centerY
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            display.widthAnchor.constraint(equalToConstant: 112),
            toggle.widthAnchor.constraint(equalToConstant: 25),
            clear.widthAnchor.constraint(equalToConstant: 25)
        ])
        refresh()
    }

    required init?(coder: NSCoder) { nil }
    override var acceptsFirstResponder: Bool { true }

    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self) }

    override func becomeFirstResponder() -> Bool {
        isRecording = true
        setRecording(true)
        refresh()
        return true
    }

    override func resignFirstResponder() -> Bool {
        finish()
        return true
    }

    override func keyDown(with event: NSEvent) {
        guard isRecording else { return super.keyDown(with: event) }
        let flags = event.modifierFlags.intersection(ModifierSpec.relevantFlags)
        let keyCode = Int(event.keyCode)
        if keyCode == kVK_Escape, flags.isEmpty {
            cancel()
            return
        }
        if [kVK_Delete, kVK_ForwardDelete].contains(keyCode), flags.isEmpty {
            save(nil)
            return
        }
        let key = MenuShortcut.specialKey(Int(event.keyCode)) ?? event.charactersIgnoringModifiers?.lowercased()
        guard let key, !key.isEmpty else { return }
        let function = key.unicodeScalars.first.map { (NSF1FunctionKey...NSF35FunctionKey).contains(Int($0.value)) } ?? false
        guard !flags.intersection([.command, .control, .option]).isEmpty || function else {
            warn("Include Command, Control, or Option, or use a function key.")
            return
        }
        let value = RecordedShortcut(keyCode: UInt32(event.keyCode), modifierBits: flags.rawValue, key: key)
        if Self.systemConflict(value) {
            warn("\(value.label) is commonly reserved by macOS.")
            return
        }
        save(value)
    }

    func cancel() {
        guard isRecording else { return }
        if window?.firstResponder === self { window?.makeFirstResponder(nil) }
        else { finish() }
    }

    private func finish() {
        guard isRecording else { return }
        isRecording = false
        setRecording(false)
        refresh()
    }

    private func save(_ value: RecordedShortcut?) {
        if let warning = validate(value) { warn(warning); return }
        shortcut = value
        cancel()
        refresh()
    }

    private func warn(_ detail: String) {
        let alert = NSAlert()
        alert.messageText = "Shortcut unavailable"
        alert.informativeText = detail
        if let window { alert.beginSheetModal(for: window) }
        else { alert.runModal() }
    }

    private func refresh() {
        display.stringValue = isRecording ? "Type shortcut…" : shortcut?.label ?? "None"
        display.textColor = isRecording ? .controlAccentColor : shortcut == nil ? .secondaryLabelColor : .labelColor
        toggle.title = isRecording ? "–" : "+"
        clear.isEnabled = shortcut != nil
    }

    private static func systemConflict(_ value: RecordedShortcut) -> Bool {
        let code = Int(value.keyCode)
        let flags = value.flags
        return (flags == .command && [kVK_Space, kVK_Tab, kVK_ANSI_Grave].contains(code))
            || (flags == [.command, .shift] && [kVK_Tab, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5].contains(code))
            || (flags == [.command, .option] && code == kVK_Escape)
            || (flags == [.command, .control] && code == kVK_ANSI_Q)
            || (flags == .control && [kVK_Space, kVK_LeftArrow, kVK_RightArrow, kVK_UpArrow, kVK_DownArrow].contains(code))
    }
}
