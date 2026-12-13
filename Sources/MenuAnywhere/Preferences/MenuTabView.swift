import AppKit

final class MenuTabView: PreferencePane {
    private(set) var recorders: [ShortcutRecorder] = []

    init(app: AppDelegate) {
        let settings = app.settings
        let values = settings.values
        let modifiers = ModifierSpec.allCases
        super.init()

        section("Triggers", first: true)
        let modifier = PreferencePopup(modifiers.map(\.label), selection: modifiers.firstIndex(of: values.mouseModifier) ?? 0) {
            settings.set(\.mouseModifier, modifiers[$0])
        }
        modifier.setAccessibilityLabel("Mouse trigger modifier")
        let mouse = PreferenceButton.checkbox("Pop up frontmost app menu with", checked: values.mouseEnabled) {
            settings.set(\.mouseEnabled, $0)
            modifier.isEnabled = $0
        }
        modifier.isEnabled = values.mouseEnabled
        add(horizontal([mouse, modifier, NSTextField(labelWithString: "+ right click")]))
        add(secondary("Additionally hold ⇧ to pop up all app menus."))
        for (kind, title, shortcut) in [
            (PopupKind.frontmost, "Frontmost app hot key", values.frontShortcut),
            (.allApps, "All apps hot key", values.allShortcut)
        ] {
            let recorder = ShortcutRecorder(label: title, shortcut: shortcut, validate: { [weak app] in
                app?.setShortcut($0, for: kind)
            }, setRecording: { [weak app] in app?.setRecording($0) })
            recorders.append(recorder)
            let label = NSTextField(labelWithString: title)
            let row = horizontal([label, NSView(), recorder])
            row.setHuggingPriority(.defaultLow, for: .horizontal)
            add(row, fullWidth: true)
        }

        section("Menu items")
        let hidden = TokenField(text: values.hiddenMenus) { settings.set(\.hiddenMenus, $0) }
        add(horizontal([NSTextField(labelWithString: "Hide menus:"), hidden]), fullWidth: true)
        add(PreferenceButton.checkbox("Hide disabled menu items", checked: values.hideDisabled) {
            settings.set(\.hideDisabled, $0)
        })
        add(PreferenceButton.checkbox("Make alternate menu items permanently visible", checked: values.showAlternates) {
            settings.set(\.showAlternates, $0)
        })
        add(PreferenceButton.checkbox("Position Apple menu below other menus", checked: values.appleLast) {
            settings.set(\.appleLast, $0)
        })
        add(PreferenceButton.checkbox("Reflect invisible menu bar for accessory apps", checked: values.showAccessoryMenus) {
            settings.set(\.showAccessoryMenus, $0)
        })

        section("Display")
        let sizes = Array(10...30)
        let selectedSize = values.textSize.flatMap { sizes.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        let size = PreferencePopup(["Default"] + sizes.map(String.init), selection: selectedSize) {
            settings.set(\.textSize, $0 == 0 ? nil : sizes[$0 - 1])
        }
        size.setAccessibilityLabel("Text size")
        let appearances = MenuAppearance.allCases
        let appearance = PreferencePopup(appearances.map(\.rawValue), selection: appearances.firstIndex(of: values.appearance) ?? 0) {
            settings.set(\.appearance, appearances[$0])
        }
        appearance.setAccessibilityLabel("Appearance")
        add(horizontal([NSTextField(labelWithString: "Text size:"), size, NSView(),
                        NSTextField(labelWithString: "Appearance:"), appearance]), fullWidth: true)
        add(PreferenceButton.checkbox("Display keyboard shortcuts", checked: values.showShortcuts) {
            settings.set(\.showShortcuts, $0)
        })
    }

    required init?(coder: NSCoder) { nil }
}
