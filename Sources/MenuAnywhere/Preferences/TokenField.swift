import AppKit

/// Comma-separated menu names remain editable as plain text while settings apply live.
final class TokenField: NSTextField, NSTextFieldDelegate {
    private let change: (String) -> Void

    init(text: String, change: @escaping (String) -> Void) {
        self.change = change
        super.init(frame: .zero)
        stringValue = text
        placeholderString = "Example — Apple, Help"
        isBezeled = true
        bezelStyle = .roundedBezel
        delegate = self
        setAccessibilityLabel("Hide menus")
    }

    required init?(coder: NSCoder) { nil }

    func controlTextDidChange(_ notification: Notification) { change(stringValue) }
}
