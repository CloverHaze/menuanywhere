import XCTest
@testable import MenuAnywhere

final class MenuModelTests: XCTestCase {
    func testHideMenuNamesAndApplePosition() {
        let nodes = [
            MenuNode(title: "Apple", kind: .submenu, isApple: true),
            MenuNode(title: "Finder", kind: .submenu), MenuNode(title: "File", kind: .submenu),
            MenuNode(title: "Help", kind: .submenu)
        ]
        let names = MenuOrdering.hiddenNames(" Help, , WINDOWS ,help")
        XCTAssertEqual(names, ["help", "windows"])
        XCTAssertEqual(MenuOrdering.topLevel(nodes, hidden: names, appleLast: true).map(\.title),
                       ["Finder", "File", "", "Apple"])
        XCTAssertEqual(MenuOrdering.topLevel(nodes, hidden: names, appleLast: false).map(\.title),
                       ["Apple", "", "Finder", "File"])
        XCTAssertEqual(MenuOrdering.topLevel(nodes, hidden: ["apple"], appleLast: false).map(\.title),
                       ["Finder", "File", "Help"])
    }

    func testFilterWithFakeMenuTree() {
        struct Reference: MenuReference {}
        struct FakeReader: MenuReading {
            func topLevel(pid: pid_t) -> [MenuNode] {
                [MenuNode(title: "File", kind: .submenu, reference: Reference())]
            }
            func children(of reference: MenuReference) -> [MenuNode] {
                [.separator, MenuNode(title: "Open"), .separator, MenuNode(title: "New", enabled: false),
                 .separator, MenuNode(title: "Close"), MenuNode(title: "Close All", isAlternate: true), .separator]
            }
            func press(_ reference: MenuReference) -> Bool { true }
        }
        let reader: MenuReading = FakeReader()
        let file = reader.topLevel(pid: 42)[0]
        let children = reader.children(of: file.reference!)
        XCTAssertEqual(MenuOrdering.filtered(children, hideDisabled: true, showAlternates: false).map(\.title),
                       ["Open", "", "Close"])
        XCTAssertEqual(MenuOrdering.filtered(children, hideDisabled: true, showAlternates: true).map(\.title),
                       ["Open", "", "Close", "Close All"])
    }

    func testAXShortcutTranslation() {
        let shortcut = MenuShortcut(character: "M", mask: 3, glyph: nil, virtualKey: nil)
        XCTAssertEqual(shortcut?.key, "m")
        XCTAssertEqual(shortcut?.modifiers, [.command, .shift, .option])
        let tab = MenuShortcut(character: nil, mask: 12, glyph: 2, virtualKey: nil)
        XCTAssertEqual(tab?.key, "\t")
        XCTAssertEqual(tab?.modifiers, [.control])
        XCTAssertEqual(MenuShortcut.label(for: tab!.key), "⇥")
        XCTAssertNil(MenuShortcut(character: "", mask: nil, glyph: 0, virtualKey: nil))
    }
}
