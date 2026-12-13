import AppKit
import ApplicationServices

final class Permissions {
    private var timer: Timer?
    private var window: NSWindow?
    private(set) var trusted = AXIsProcessTrusted()
    var didChange: ((Bool) -> Void)?

    func start() {
        // macOS does not expose a public notification for changes to this TCC grant.
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.refresh() }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func refresh() {
        let current = AXIsProcessTrusted()
        guard current != trusted else { return }
        trusted = current
        if current { window?.close() }
        didChange?(current)
    }

    func showOnboarding() {
        guard !trusted else { return }
        if let window {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 450, height: 235),
            styleMask: [.titled, .closable], backing: .buffered, defer: false
        )
        window.title = AppInfo.name
        window.isReleasedWhenClosed = false
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.widthAnchor.constraint(equalToConstant: 52).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 52).isActive = true
        let heading = NSTextField(labelWithString: "Enable Accessibility")
        heading.font = .systemFont(ofSize: 20, weight: .semibold)
        let detail = NSTextField(wrappingLabelWithString:
            "Allow \(AppInfo.name) in Privacy & Security → Accessibility so it can read and run the frontmost app’s menu commands.")
        detail.maximumNumberOfLines = 3
        detail.preferredMaxLayoutWidth = 375
        detail.alignment = .center
        let button = NSButton(title: "Open Accessibility Settings", target: self, action: #selector(openSettings))
        button.bezelStyle = .rounded
        button.keyEquivalent = "\r"
        let stack = NSStackView(views: [icon, heading, detail, button])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        if let content = window.contentView {
            content.addSubview(stack)
            NSLayoutConstraint.activate([
                stack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
                stack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
                stack.widthAnchor.constraint(lessThanOrEqualToConstant: 390)
            ])
        }
        self.window = window
        window.center()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    @objc func openSettings() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    deinit { timer?.invalidate() }
}
