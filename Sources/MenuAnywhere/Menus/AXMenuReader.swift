import ApplicationServices
import Foundation

private struct AXMenuReference: MenuReference {
    let element: AXUIElement
}

final class AXMenuReader: MenuReading {
    init() {
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.5)
    }

    func topLevel(pid: pid_t) -> [MenuNode] {
        let app = AXUIElementCreateApplication(pid)
        guard let bar = attribute(app, kAXMenuBarAttribute) else { return [] }
        let deadline = ProcessInfo.processInfo.systemUptime + 0.6
        var rows: [MenuNode] = []
        for (index, item) in children(element(bar)).enumerated() {
            guard ProcessInfo.processInfo.systemUptime < deadline else { break }
            let values = attributes(item, [kAXRoleAttribute, kAXTitleAttribute, kAXDescriptionAttribute,
                                           kAXIdentifierAttribute, kAXEnabledAttribute])
            guard values[kAXRoleAttribute] as? String == kAXMenuBarItemRole else { continue }
            let title = values[kAXTitleAttribute] as? String ?? ""
            let description = values[kAXDescriptionAttribute] as? String ?? ""
            let identifier = values[kAXIdentifierAttribute] as? String ?? ""
            let apple = title == "\u{f8ff}" || (index == 0 && (
                title.caseInsensitiveCompare("Apple") == .orderedSame || description.lowercased() == "apple"
                || identifier.lowercased().contains("applemenu")))
            guard apple || !title.isEmpty else { continue }
            rows.append(MenuNode(title: apple ? "Apple" : title, kind: .submenu,
                                 enabled: values[kAXEnabledAttribute] as? Bool ?? true,
                                 reference: AXMenuReference(element: item), isApple: apple))
        }
        return rows
    }

    func children(of reference: MenuReference) -> [MenuNode] {
        guard let reference = reference as? AXMenuReference else { return [] }
        let parent = reference.element
        let deadline = ProcessInfo.processInfo.systemUptime + 0.8
        let direct = children(parent)
        var entries = direct
        if let first = direct.first, attribute(first, kAXRoleAttribute) as? String == kAXMenuRole {
            entries = children(first)
        }
        var rows: [Item] = []
        for entry in entries {
            guard ProcessInfo.processInfo.systemUptime < deadline else { break }
            if let row = readItem(entry) { rows.append(row) }
        }
        let primaries = rows.filter { $0.primary == nil }
        var ordered: [MenuNode] = []
        for row in primaries {
            ordered.append(row.node)
            ordered += rows.filter { $0.primary.map { CFEqual($0, row.element) } ?? false }.map(\.node)
        }
        ordered += rows.filter { row in
            guard let primary = row.primary else { return false }
            return !primaries.contains { CFEqual($0.element, primary) }
        }.map(\.node)
        return ordered
    }

    func press(_ reference: MenuReference) -> Bool {
        guard let reference = reference as? AXMenuReference else { return false }
        let result = AXUIElementPerformAction(reference.element, kAXPressAction as CFString)
        // AX may time out while a successful press is opening a modal dialog.
        return result == .success || result == .cannotComplete
    }

    private typealias Item = (node: MenuNode, element: AXUIElement, primary: AXUIElement?)

    private func readItem(_ item: AXUIElement) -> Item? {
        let mark = "AXMenuItemMarkChar"
        let character = "AXMenuItemCmdChar"
        let modifiers = "AXMenuItemCmdModifiers"
        let glyph = "AXMenuItemCmdGlyph"
        let virtualKey = "AXMenuItemCmdVirtualKey"
        let primaryElement = "AXMenuItemPrimaryUIElement"
        let keys = [kAXRoleAttribute, kAXSubroleAttribute, kAXTitleAttribute, kAXEnabledAttribute,
                    kAXChildrenAttribute, mark, character, modifiers, glyph, virtualKey, primaryElement]
        let values = attributes(item, keys)
        let role = values[kAXRoleAttribute] as? String
        let subrole = values[kAXSubroleAttribute] as? String
        if role == "AXSeparator" || subrole == "AXSeparator" {
            return (.separator, item, nil)
        }
        guard role == kAXMenuItemRole else { return nil }
        let title = values[kAXTitleAttribute] as? String ?? ""
        let nested = values[kAXChildrenAttribute] as? [AXUIElement] ?? []
        let enabled = values[kAXEnabledAttribute] as? Bool ?? true
        if title.isEmpty {
            return nested.isEmpty && !enabled ? (.separator, item, nil) : nil
        }
        let markValue = values[mark] as? String ?? ""
        let hasMark = !markValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let mixed = ["-", "–", "−", "—"].contains(markValue)
        let shortcut = MenuShortcut(character: values[character] as? String, mask: values[modifiers] as? Int,
                                    glyph: values[glyph] as? Int, virtualKey: values[virtualKey] as? Int)
        let primary = (values[primaryElement] as? AXUIElementBox)?.value
        let alternate = primary.flatMap { CFEqual($0, item) ? nil : $0 }
        let node = MenuNode(title: title, kind: nested.isEmpty ? .command : .submenu, enabled: enabled,
                            mark: hasMark ? (mixed ? .mixed : .checked) : .none, shortcut: shortcut,
                            reference: AXMenuReference(element: item), isAlternate: alternate != nil)
        return (node, item, alternate)
    }

    private struct AXUIElementBox { let value: AXUIElement }

    private func attributes(_ item: AXUIElement, _ keys: [String]) -> [String: Any] {
        var result: CFArray?
        guard AXUIElementCopyMultipleAttributeValues(item, keys as CFArray, [], &result) == .success,
              let values = result as? [AnyObject] else { return [:] }
        return Dictionary(uniqueKeysWithValues: zip(keys, values).compactMap { key, value -> (String, Any)? in
            let type = CFGetTypeID(value)
            guard type != CFNullGetTypeID(), type != AXValueGetTypeID() else { return nil }
            return (key, type == AXUIElementGetTypeID() ? AXUIElementBox(value: element(value)) : value)
        })
    }

    private func children(_ item: AXUIElement) -> [AXUIElement] {
        attribute(item, kAXChildrenAttribute) as? [AXUIElement] ?? []
    }

    private func attribute(_ item: AXUIElement, _ key: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(item, key as CFString, &value) == .success else { return nil }
        return value
    }

    private func element(_ value: CFTypeRef) -> AXUIElement {
        unsafeDowncast(value, to: AXUIElement.self)
    }
}
