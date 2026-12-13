import AppKit

final class MenuPresenter {
    let source = MenuSource()
    private var popup: NSMenu?
    private var pending: UUID?
    var utilityRows: ((MenuBuilder) -> [NSMenuItem])?

    func cancel() {
        pending = nil
        popup?.cancelTracking()
    }

    func toggle(kind: PopupKind, app: NSRunningApplication?, location: NSPoint, settings: SettingsValues,
                preview: Bool = false) {
        if popup != nil || pending != nil { cancel(); return }
        let builder = MenuBuilder(settings: settings, source: source) { [weak self] reference, app, background in
            guard let self else { return }
            MenuActionRunner(source: self.source).run(reference, in: app, background: background)
        }
        let menu = builder.makeMenu()
        let request = UUID()
        pending = request
        if kind == .allApps {
            let rows = allRows(frontmost: app, builder: builder, settings: settings)
            builder.fill(menu, rows: rows)
            display(menu, builder: builder, location: location, request: request)
            return
        }
        if preview {
            builder.fill(menu, rows: previewRows(builder))
            display(menu, builder: builder, location: location, request: request)
            return
        }
        guard let app, app.activationPolicy == .regular || settings.showAccessoryMenus else {
            builder.fill(menu, rows: [])
            display(menu, builder: builder, location: location, request: request)
            return
        }
        source.topLevel(pid: app.processIdentifier) { [weak self] nodes in
            guard let self, self.pending == request else { return }
            if nodes.isEmpty, app.activationPolicy == .accessory {
                self.pending = nil
                return
            }
            builder.fill(menu, rows: builder.topRows(nodes, app: app, background: false))
            self.display(menu, builder: builder, location: location, request: request)
        }
    }

    private func allRows(frontmost: NSRunningApplication?, builder: MenuBuilder,
                         settings: SettingsValues) -> [NSMenuItem] {
        let apps = RunningAppsProvider.applications()
        let hidden = MenuOrdering.hiddenNames(settings.hiddenMenus)
        var rows = apps.map { app in
            let name = app.localizedName ?? "Application"
            let item = NSMenuItem(title: name, action: nil, keyEquivalent: "")
            let background = app.processIdentifier != frontmost?.processIdentifier
            if !background { builder.bold(item) }
            item.image = builder.scaledImage(app.icon)
            builder.lazySubmenu(for: item) { [weak self, weak builder] done in
                guard let self, let builder else { return }
                self.source.topLevel(pid: app.processIdentifier) { nodes in
                    let result = nodes.filter { !$0.isApple }
                    let activate = builder.command("Activate \(name)") { MenuActionRunner.activate(app) }
                    let menus = builder.topRows(result, app: app, background: background)
                    done(menus.isEmpty ? [activate, .separator(), builder.message("No menus available")] :
                         [activate, .separator()] + menus)
                }
            }
            return item
        }
        var apple: NSMenuItem?
        if !hidden.contains("apple") {
            let item = NSMenuItem(title: "Apple", action: nil, keyEquivalent: "")
            item.image = builder.scaledImage(NSImage(systemSymbolName: "apple.logo", accessibilityDescription: nil))
            let provider = frontmost ?? apps.first
            builder.lazySubmenu(for: item) { [weak self, weak builder] done in
                guard let self, let builder, let provider else { done([]); return }
                self.source.topLevel(pid: provider.processIdentifier) { nodes in
                    guard let reference = nodes.first(where: \.isApple)?.reference else { done([]); return }
                    self.source.children(reference) { entries in
                        let entries = MenuOrdering.filtered(entries, hideDisabled: settings.hideDisabled,
                                                            showAlternates: settings.showAlternates)
                        done(entries.map { builder.row($0, app: nil, background: false) })
                    }
                }
            }
            apple = item
        }
        if !settings.appleLast, let apple {
            rows = rows.isEmpty ? [apple] : [apple, .separator()] + rows
        }
        let utility = NSMenuItem(title: AppInfo.name, action: nil, keyEquivalent: "")
        utility.image = builder.scaledImage(NSApp.applicationIconImage)
        let submenu = builder.makeMenu()
        builder.fill(submenu, rows: utilityRows?(builder) ?? [])
        utility.submenu = submenu
        if rows.last?.isSeparatorItem == false { rows.append(.separator()) }
        if settings.appleLast, let apple { rows.append(apple) }
        rows.append(utility)
        return rows
    }

    private func previewRows(_ builder: MenuBuilder) -> [NSMenuItem] {
        ["Preview", "File", "Edit", "View", "Window", "Help"].enumerated().map { index, name in
            let item = NSMenuItem(title: name, action: nil, keyEquivalent: "")
            if index == 0 { builder.bold(item) }
            let submenu = builder.makeMenu()
            submenu.addItem(builder.message("No app selected"))
            item.submenu = submenu
            return item
        }
    }

    private func display(_ menu: NSMenu, builder: MenuBuilder, location: NSPoint,
                         request: UUID) {
        guard pending == request else { return }
        pending = nil
        popup = menu
        _ = menu.popUp(positioning: nil, at: location, in: nil)
        popup = nil
        builder.selection?()
    }
}
