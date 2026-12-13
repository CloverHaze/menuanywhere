import AppKit

final class MenuBuilder: NSObject, NSMenuDelegate {
    private final class Branch {
        weak var menu: NSMenu?
        let delay: TimeInterval
        let load: (@escaping ([NSMenuItem]) -> Void) -> Void
        var generation = 0
        var loading = false
        var loaded = false

        init(menu: NSMenu, delay: TimeInterval, load: @escaping (@escaping ([NSMenuItem]) -> Void) -> Void) {
            self.menu = menu
            self.delay = delay
            self.load = load
        }
    }

    private let settings: SettingsValues
    private let source: MenuSource
    private let action: (MenuReference, NSRunningApplication?, Bool) -> Void
    private var branches: [ObjectIdentifier: Branch] = [:]
    private var commands: [ObjectIdentifier: () -> Void] = [:]
    private(set) var selection: (() -> Void)?

    init(settings: SettingsValues, source: MenuSource,
         action: @escaping (MenuReference, NSRunningApplication?, Bool) -> Void) {
        self.settings = settings
        self.source = source
        self.action = action
    }

    func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.allowsContextMenuPlugIns = false
        menu.delegate = self
        menu.appearance = settings.appearance.appKit
        if let size = settings.textSize, (10...30).contains(size) {
            menu.font = .menuFont(ofSize: CGFloat(size))
        }
        return menu
    }

    func fill(_ menu: NSMenu, rows: [NSMenuItem], emptyTitle: String = "No menus available") {
        if rows.isEmpty { menu.addItem(message(emptyTitle)) }
        else { rows.forEach(menu.addItem) }
    }

    func message(_ text: String) -> NSMenuItem {
        let item = NSMenuItem(title: text, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    func topRows(_ nodes: [MenuNode], app: NSRunningApplication, background: Bool) -> [NSMenuItem] {
        let hidden = MenuOrdering.hiddenNames(settings.hiddenMenus)
        let visible = MenuOrdering.filtered(nodes, hideDisabled: settings.hideDisabled, showAlternates: settings.showAlternates)
        let ordered = MenuOrdering.topLevel(visible, hidden: hidden, appleLast: settings.appleLast)
        let appMenu = nodes.first { !$0.isApple }
        return ordered.map { node in
            let item = row(node, app: app, background: background)
            if node.isApple {
                item.image = scaledImage(NSImage(systemSymbolName: "apple.logo", accessibilityDescription: nil))
            } else if node.title == appMenu?.title {
                bold(item)
            }
            return item
        }
    }

    func row(_ node: MenuNode, app: NSRunningApplication?, background: Bool) -> NSMenuItem {
        if node.kind == .separator { return .separator() }
        let item = NSMenuItem(title: node.title, action: nil, keyEquivalent: "")
        item.isEnabled = node.enabled
        switch node.mark {
        case .checked: item.state = .on
        case .mixed: item.state = .mixed
        case .none: break
        }
        if settings.showShortcuts, let shortcut = node.shortcut {
            item.keyEquivalent = shortcut.key
            item.keyEquivalentModifierMask = shortcut.modifiers
        }
        guard let reference = node.reference else { return item }
        if node.kind == .submenu {
            lazySubmenu(for: item, delay: settings.submenuDelay.seconds) { [weak self] done in
                guard let self else { return }
                self.source.children(reference) { [weak self] nodes in
                    guard let self else { return }
                    let rows = MenuOrdering.filtered(nodes, hideDisabled: self.settings.hideDisabled,
                                                     showAlternates: self.settings.showAlternates)
                    done(rows.map { self.row($0, app: app, background: background) })
                }
            }
        } else {
            attach(item) { [action] in action(reference, app, background) }
        }
        return item
    }

    func lazySubmenu(for item: NSMenuItem, delay: TimeInterval = 0,
                     load: @escaping (@escaping ([NSMenuItem]) -> Void) -> Void) {
        let submenu = makeMenu()
        submenu.title = item.title
        submenu.addItem(message("Loading…"))
        branches[ObjectIdentifier(submenu)] = Branch(menu: submenu, delay: delay, load: load)
        item.submenu = submenu
    }

    func command(_ title: String, perform: @escaping () -> Void) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        attach(item, perform: perform)
        return item
    }

    func bold(_ item: NSMenuItem) {
        item.attributedTitle = NSAttributedString(
            string: item.title,
            attributes: [.font: NSFont.boldSystemFont(ofSize: settings.textSize.map(CGFloat.init) ?? NSFont.menuFont(ofSize: 0).pointSize)]
        )
    }

    func scaledImage(_ image: NSImage?) -> NSImage? {
        guard let image = image?.copy() as? NSImage else { return nil }
        let side = settings.textSize.map { max(10, CGFloat($0) + 1) } ?? 15
        image.size = NSSize(width: side, height: side)
        return image
    }

    private func attach(_ item: NSMenuItem, perform: @escaping () -> Void) {
        item.target = self
        item.action = #selector(choose(_:))
        commands[ObjectIdentifier(item)] = perform
    }

    @objc private func choose(_ item: NSMenuItem) { selection = commands[ObjectIdentifier(item)] }

    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        guard let submenu = item?.submenu, let branch = branches[ObjectIdentifier(submenu)], branch.delay == 0,
              settings.submenuDelay == .instant else { return }
        begin(branch)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        if let branch = branches[ObjectIdentifier(menu)] {
            if !branch.loaded && !branch.loading {
                forgetContents(of: menu)
                menu.addItem(message("Loading…"))
            }
            begin(branch)
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        guard let branch = branches[ObjectIdentifier(menu)] else { return }
        branch.generation += 1
        branch.loaded = false
        branch.loading = false
    }

    private func begin(_ branch: Branch) {
        guard !branch.loading, !branch.loaded else { return }
        branch.loading = true
        let generation = branch.generation
        let load = { [weak self, weak branch] in
            guard let self, let branch, branch.generation == generation, let menu = branch.menu else { return }
            branch.load { [weak self, weak branch, weak menu] rows in
                guard let self, let branch, let menu, branch.generation == generation else { return }
                let stale = menu.items
                self.fill(menu, rows: rows, emptyTitle: "No items available")
                self.forget(stale, in: menu)
                branch.loading = false
                branch.loaded = true
            }
        }
        if branch.delay == 0 { load() }
        else {
            let timer = Timer(timeInterval: branch.delay, repeats: false) { _ in load() }
            RunLoop.main.add(timer, forMode: .eventTracking)
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func forgetContents(of menu: NSMenu) {
        forget(menu.items, in: menu)
    }

    private func forget(_ items: [NSMenuItem], in menu: NSMenu) {
        for item in items {
            commands.removeValue(forKey: ObjectIdentifier(item))
            if let submenu = item.submenu {
                branches.removeValue(forKey: ObjectIdentifier(submenu))
                forgetContents(of: submenu)
            }
            menu.removeItem(item)
        }
    }
}
