import AppKit

final class UpdatesTabView: PreferencePane {
    private unowned let app: AppDelegate
    private let lastChecked = NSTextField(labelWithString: "")
    private let message = NSTextField(wrappingLabelWithString: "")
    private var checkButton: PreferenceButton?

    init(app: AppDelegate) {
        self.app = app
        let settings = app.settings
        super.init()
        section("Software updates", first: true)
        add(PreferenceButton.checkbox("Check for updates automatically", checked: settings.values.autoCheckUpdates) {
            [weak app] enabled in
            settings.set(\.autoCheckUpdates, enabled)
            if enabled { app?.updates.checkIfDue() }
        })
        let check = PreferenceButton("Check Now") { [weak app] _ in app?.updates.check() }
        checkButton = check
        add(check)
        lastChecked.textColor = .secondaryLabelColor
        add(lastChecked)
        message.textColor = .secondaryLabelColor
        message.maximumNumberOfLines = 3
        add(message, fullWidth: true)

        section("Installed version")
        add(NSTextField(labelWithString: "\(AppInfo.name) \(AppInfo.version)"))
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    func refresh() {
        lastChecked.stringValue = app.settings.values.lastUpdateCheck.map {
            "Last checked " + $0.formatted(date: .abbreviated, time: .shortened)
        } ?? "Last checked never"
        message.stringValue = app.updates.message
        checkButton?.isEnabled = !app.updates.checking
    }
}
