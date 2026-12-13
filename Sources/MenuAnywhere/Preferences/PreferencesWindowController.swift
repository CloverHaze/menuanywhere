import AppKit

final class PreferencesWindowController: NSWindowController, NSToolbarDelegate, NSWindowDelegate {
    private enum Tab: String, CaseIterable {
        case menu = "Menu", advanced = "Advanced", updates = "Updates"
        var symbol: String {
            switch self {
            case .menu: return "macwindow"
            case .advanced: return "gearshape"
            case .updates: return "arrow.clockwise.circle"
            }
        }
        var identifier: NSToolbarItem.Identifier { .init(rawValue: rawValue) }
    }

    private unowned let app: AppDelegate
    private var tab: Tab = .menu
    private var recorders: [ShortcutRecorder] = []

    init(app: AppDelegate) {
        self.app = app
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 472, height: 445),
            styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false
        )
        window.title = "\(AppInfo.name) Preferences"
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        let toolbar = NSToolbar(identifier: "preferences")
        toolbar.delegate = self
        toolbar.displayMode = .iconAndLabel
        toolbar.allowsUserCustomization = false
        window.toolbarStyle = .preference
        window.toolbar = toolbar
        toolbar.selectedItemIdentifier = tab.identifier
        reload()
        window.center()
    }

    required init?(coder: NSCoder) { nil }

    func open() {
        if window?.isVisible == false { reload() }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func reload() {
        recorders.forEach { $0.cancel() }
        recorders.removeAll()
        switch tab {
        case .menu:
            let view = MenuTabView(app: app)
            recorders = view.recorders
            window?.contentView = view
        case .advanced:
            window?.contentView = AdvancedTabView(app: app) { [weak self] in self?.reload() }
        case .updates:
            window?.contentView = UpdatesTabView(app: app)
        }
        window?.recalculateKeyViewLoop()
    }

    func refreshStatus() {
        (window?.contentView as? AdvancedTabView)?.refresh()
    }

    func refreshUpdates() {
        (window?.contentView as? UpdatesTabView)?.refresh()
    }

    func windowWillClose(_ notification: Notification) { recorders.forEach { $0.cancel() } }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        Tab.allCases.map(\.identifier)
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        Tab.allCases.map(\.identifier)
    }

    func toolbarSelectableItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        Tab.allCases.map(\.identifier)
    }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier identifier: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        guard let tab = Tab(rawValue: identifier.rawValue) else { return nil }
        let item = NSToolbarItem(itemIdentifier: identifier)
        item.label = tab.rawValue
        item.image = tab == .menu ? StatusIcon.template :
            NSImage(systemSymbolName: tab.symbol, accessibilityDescription: tab.rawValue)
        item.target = self
        item.action = #selector(selectTab(_:))
        return item
    }

    @objc private func selectTab(_ sender: NSToolbarItem) {
        guard let next = Tab(rawValue: sender.itemIdentifier.rawValue), tab != next else { return }
        tab = next
        reload()
    }
}

final class PreferenceButton: NSButton {
    private let perform: (PreferenceButton) -> Void

    init(_ title: String, perform: @escaping (PreferenceButton) -> Void) {
        self.perform = perform
        super.init(frame: .zero)
        self.title = title
        bezelStyle = .rounded
        target = self
        action = #selector(clicked)
    }

    required init?(coder: NSCoder) { nil }
    @objc private func clicked() { perform(self) }

    static func checkbox(_ title: String, checked: Bool, change: @escaping (Bool) -> Void) -> PreferenceButton {
        let button = PreferenceButton(title) { change($0.state == .on) }
        button.setButtonType(.switch)
        button.state = checked ? .on : .off
        return button
    }
}

final class PreferencePopup: NSPopUpButton {
    private let change: (Int) -> Void

    init(_ options: [String], selection: Int, change: @escaping (Int) -> Void) {
        self.change = change
        super.init(frame: .zero, pullsDown: false)
        addItems(withTitles: options)
        selectItem(at: selection)
        target = self
        action = #selector(changed)
    }

    required init?(coder: NSCoder) { nil }
    @objc private func changed() { change(indexOfSelectedItem) }
}

class PreferencePane: NSView {
    let body = NSStackView()

    init() {
        super.init(frame: .zero)
        body.orientation = .vertical
        body.alignment = .leading
        body.spacing = 8
        body.translatesAutoresizingMaskIntoConstraints = false
        addSubview(body)
        NSLayoutConstraint.activate([
            body.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 25),
            body.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -25),
            body.topAnchor.constraint(equalTo: topAnchor, constant: 17),
            body.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -16)
        ])
    }

    required init?(coder: NSCoder) { nil }

    func add(_ view: NSView, fullWidth: Bool = false) {
        body.addArrangedSubview(view)
        if fullWidth { view.widthAnchor.constraint(equalTo: body.widthAnchor).isActive = true }
    }

    func section(_ text: String, first: Bool = false) {
        if !first {
            let rule = NSBox()
            rule.boxType = .separator
            add(rule, fullWidth: true)
            body.setCustomSpacing(11, after: rule)
        }
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
        add(label)
    }

    func horizontal(_ views: [NSView], spacing: CGFloat = 8) -> NSStackView {
        let row = NSStackView(views: views)
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = spacing
        return row
    }

    func secondary(_ text: String) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.textColor = .secondaryLabelColor
        field.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        return field
    }
}
