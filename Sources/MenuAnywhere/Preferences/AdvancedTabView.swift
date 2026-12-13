import AppKit

final class AdvancedTabView: PreferencePane {
    private unowned let app: AppDelegate
    private let permissionLabel = NSTextField(labelWithString: "")
    private let loginLabel = NSTextField(labelWithString: "")
    private var loginButton: PreferenceButton?
    private var fixButton: PreferenceButton?

    init(app: AppDelegate, reload: @escaping () -> Void) {
        self.app = app
        let settings = app.settings
        super.init()
        section("Application", first: true)
        let login = PreferenceButton.checkbox("Launch at login", checked: LaunchAtLogin.enabled) { [weak self] enabled in
            LaunchAtLogin.setEnabled(enabled)
            self?.refresh()
        }
        loginButton = login
        add(login)
        loginLabel.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        loginLabel.textColor = .secondaryLabelColor
        add(loginLabel)
        add(PreferenceButton.checkbox("Show status item in menu bar", checked: settings.values.showStatusItem) {
            settings.set(\.showStatusItem, $0)
        })

        section("Popup behavior")
        let delays = SubmenuDelay.allCases
        let delay = PreferencePopup(delays.map(\.rawValue), selection: delays.firstIndex(of: settings.values.submenuDelay) ?? 1) {
            settings.set(\.submenuDelay, delays[$0])
        }
        delay.setAccessibilityLabel("Submenu open delay")
        add(horizontal([NSTextField(labelWithString: "Submenu open delay:"), delay]))
        add(PreferenceButton("Test popup") { [weak app] _ in onMenuRunLoop { app?.testPopup() } })

        section("Accessibility")
        permissionLabel.textColor = .secondaryLabelColor
        let fix = PreferenceButton("Open Accessibility Settings") { [weak app] _ in app?.permissions.openSettings() }
        fixButton = fix
        add(horizontal([permissionLabel, NSView(), fix]), fullWidth: true)

        section("Restore defaults")
        add(PreferenceButton("Reset all settings…") { [weak self] _ in
            guard let window = self?.window else { return }
            let alert = NSAlert()
            alert.messageText = "Reset all settings?"
            alert.informativeText = "This restores the default menu, trigger, update, and login settings."
            alert.addButton(withTitle: "Reset")
            alert.addButton(withTitle: "Cancel")
            alert.beginSheetModal(for: window) { response in
                guard response == .alertFirstButtonReturn else { return }
                settings.reset()
                if LaunchAtLogin.enabled { LaunchAtLogin.setEnabled(false) }
                reload()
            }
        })
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    func refresh() {
        permissionLabel.stringValue = app.permissions.trusted ? "Access granted" : "Access required"
        fixButton?.isEnabled = !app.permissions.trusted
        loginButton?.state = LaunchAtLogin.enabled ? .on : .off
        loginLabel.stringValue = LaunchAtLogin.needsApproval
            ? "Waiting for approval in System Settings." : "Start \(AppInfo.name) when you sign in."
    }
}
