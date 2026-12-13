import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let settings = Settings()
    let presenter = MenuPresenter()
    let hotKeys = HotKeyManager()
    private let eventTap = EventTap()
    private var previousApp: NSRunningApplication?
    let permissions = Permissions()
    private(set) lazy var updates = UpdateStatus(settings: settings)
    private var status: NSStatusItem?
    private lazy var preferences = PreferencesWindowController(app: self)
    private var preferencesShown = false
    private var recording = false
    private var mouseTapAvailable = true

    func applicationDidFinishLaunching(_ notification: Notification) {
        permissions.didChange = { [weak self] trusted in
            self?.configureTriggers()
            self?.updateStatus()
            if self?.preferencesShown == true { self?.preferences.refreshStatus() }
            if !trusted { self?.presenter.cancel() }
        }
        permissions.start()
        previousApp = NSWorkspace.shared.frontmostApplication
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appActivated(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil
        )
        hotKeys.onTrigger = { [weak self] kind in
            onMenuRunLoop { self?.trigger(kind) }
        }
        eventTap.match = { [weak self] flags in
            guard let self, self.permissions.trusted, !self.recording, self.settings.values.mouseEnabled else { return nil }
            return self.settings.values.mouseModifier.popup(for: flags)
        }
        eventTap.onTrigger = { [weak self] kind in self?.trigger(kind) }
        configureTriggers()
        settings.didChange = { [weak self] old, new in
            guard let self else { return }
            if old.frontShortcut != new.frontShortcut || old.allShortcut != new.allShortcut { self.configureTriggers() }
            if old.mouseEnabled != new.mouseEnabled { self.configureTriggers() }
            if old.showStatusItem != new.showStatusItem || old.mouseEnabled != new.mouseEnabled { self.updateStatus() }
        }
        presenter.utilityRows = { [weak self] builder in
            [
                builder.command("Preferences…") { self?.showPreferences() },
                builder.command("Launch at login") { self?.toggleLogin() },
                .separator(),
                builder.command("Quit") { self?.quit() }
            ]
        }
        updateStatus()
        if !permissions.trusted { permissions.showOnboarding() }
        updates.didChange = { [weak self] in
            if self?.preferencesShown == true { self?.preferences.refreshUpdates() }
        }
        updates.checkIfDue()
    }

    func updateStatus() {
        if !settings.values.showStatusItem && permissions.trusted && mouseTapAvailable {
            if let status { NSStatusBar.system.removeStatusItem(status) }
            status = nil
            return
        }
        if status == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            let menu = NSMenu()
            menu.delegate = self
            menu.autoenablesItems = false
            item.menu = menu
            status = item
        }
        let ready = permissions.trusted && mouseTapAvailable
        status?.button?.image = ready ? StatusIcon.template : NSImage(
            systemSymbolName: "exclamationmark.triangle", accessibilityDescription: "Permissions required"
        )
        status?.button?.toolTip = ready ? AppInfo.name : "\(AppInfo.name) needs permission"
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if !permissions.trusted { add("Enable Accessibility…", #selector(fixPermission), to: menu) }
        else if !mouseTapAvailable { add("Enable Input Monitoring…", #selector(fixInputMonitoring), to: menu) }
        add("Preferences…", #selector(showPreferences), to: menu, key: ",")
        add("Pop up frontmost app menu", #selector(showFrontmost), to: menu).isEnabled = permissions.trusted
        add("Pop up all app menus", #selector(showAll), to: menu).isEnabled = permissions.trusted
        let login = add("Launch at login", #selector(toggleLogin), to: menu)
        login.state = LaunchAtLogin.enabled ? .on : .off
        menu.addItem(.separator())
        add("Quit", #selector(quit), to: menu)
    }

    @discardableResult
    func add(_ title: String, _ action: Selector, to menu: NSMenu, key: String = "") -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func appActivated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
        previousApp = app
        if !mouseTapAvailable {
            configureTriggers()
            updateStatus()
        }
        updates.checkIfDue()
    }

    private func configureTriggers() {
        let enabled = permissions.trusted
        hotKeys.set(enabled && !recording ? settings.values.frontShortcut : nil, for: .frontmost)
        hotKeys.set(enabled && !recording ? settings.values.allShortcut : nil, for: .allApps)
        mouseTapAvailable = !enabled || !settings.values.mouseEnabled || eventTap.start()
        if !enabled || !settings.values.mouseEnabled { eventTap.stop() }
    }

    func setRecording(_ active: Bool) {
        recording = active
        configureTriggers()
        if active { presenter.cancel() }
    }

    func setShortcut(_ shortcut: RecordedShortcut?, for kind: PopupKind) -> String? {
        let other = kind == .frontmost ? settings.values.allShortcut : settings.values.frontShortcut
        if shortcut?.matches(other) == true { return "This shortcut is already assigned to the other popup." }
        if !hotKeys.set(shortcut, for: kind) { return "macOS or another app already registered this shortcut." }
        if recording || !permissions.trusted { hotKeys.set(nil, for: kind) }
        if kind == .frontmost { settings.set(\.frontShortcut, shortcut) }
        else { settings.set(\.allShortcut, shortcut) }
        return nil
    }

    @objc func showPreferences() {
        preferencesShown = true
        preferences.open()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPreferences()
        return false
    }

    func trigger(_ kind: PopupKind) {
        permissions.refresh()
        guard permissions.trusted, !recording else { return }
        let current = NSWorkspace.shared.frontmostApplication
        let app = current?.processIdentifier == ProcessInfo.processInfo.processIdentifier ? previousApp : current
        presenter.toggle(kind: kind, app: app, location: NSEvent.mouseLocation, settings: settings.values)
    }

    func testPopup() {
        if permissions.trusted, previousApp?.isTerminated == false { trigger(.frontmost) }
        else {
            presenter.toggle(kind: .frontmost, app: nil, location: NSEvent.mouseLocation,
                             settings: settings.values, preview: true)
        }
    }

    @objc private func showFrontmost() { onMenuRunLoop { [weak self] in self?.trigger(.frontmost) } }
    @objc private func showAll() { onMenuRunLoop { [weak self] in self?.trigger(.allApps) } }
    @objc func fixPermission() { permissions.showOnboarding() }
    @objc func toggleLogin() {
        LaunchAtLogin.setEnabled(!LaunchAtLogin.enabled)
        if preferencesShown { preferences.refreshStatus() }
    }

    @objc private func fixInputMonitoring() {
        _ = CGRequestListenEventAccess()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }
    @objc func quit() { NSApp.terminate(nil) }
}
