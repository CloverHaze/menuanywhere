import AppKit
import XCTest
@testable import MenuAnywhere

final class SettingsTests: XCTestCase {
    func testSettingsPersistAndReset() {
        let suite = "MenuAnywhereTests.\(UUID())"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = Settings(defaults: defaults)
        XCTAssertEqual(settings.values, SettingsValues())
        settings.set(\.hiddenMenus, "Help")
        settings.set(\.textSize, 30)
        settings.set(\.frontShortcut, RecordedShortcut(keyCode: 18, modifierBits: NSEvent.ModifierFlags.control.rawValue, key: "1"))
        XCTAssertEqual(Settings(defaults: defaults).values, settings.values)
        settings.reset()
        XCTAssertEqual(Settings(defaults: defaults).values, SettingsValues())
    }

    func testMouseModifierMatchesExactFlagsAndShiftVariant() {
        XCTAssertEqual(ModifierSpec.command.popup(for: [.command, .capsLock]), .frontmost)
        XCTAssertEqual(ModifierSpec.command.popup(for: [.command, .shift]), .allApps)
        XCTAssertNil(ModifierSpec.command.popup(for: [.command, .option]))
        XCTAssertEqual(ModifierSpec.commandOption.popup(for: [.command, .option, .shift]), .allApps)
        XCTAssertEqual(ModifierSpec.shift.popup(for: .shift), .frontmost)
        XCTAssertNil(ModifierSpec.shift.popup(for: [.command, .shift]))
    }
}
