import AppKit
import Carbon

struct MenuShortcut: Equatable {
    var key: String
    var modifiers: NSEvent.ModifierFlags

    init?(character: String?, mask: Int?, glyph: Int?, virtualKey: Int?) {
        let key = glyph.flatMap(Self.glyphKey) ?? character.flatMap { $0.isEmpty ? nil : $0.lowercased() }
            ?? virtualKey.flatMap(Self.specialKey)
        guard let key else { return nil }
        self.key = key
        let mask = mask ?? 0
        modifiers = []
        if mask & 1 != 0 { modifiers.insert(.shift) }
        if mask & 2 != 0 { modifiers.insert(.option) }
        if mask & 4 != 0 { modifiers.insert(.control) }
        if mask & 8 == 0 { modifiers.insert(.command) }
    }

    static func symbol(_ mask: NSEvent.ModifierFlags) -> String {
        [(NSEvent.ModifierFlags.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
            .filter { mask.contains($0.0) }.map(\.1).joined()
    }

    static func label(for key: String) -> String {
        if let scalar = key.unicodeScalars.first, (NSF1FunctionKey...NSF35FunctionKey).contains(Int(scalar.value)) {
            return "F\(Int(scalar.value) - NSF1FunctionKey + 1)"
        }
        return [
            "\r": "↩", "\t": "⇥", "\u{3}": "⌤", "\u{8}": "⌫", "\u{7f}": "⌫", "\u{1b}": "⎋", " ": "Space",
            function(NSUpArrowFunctionKey): "↑", function(NSDownArrowFunctionKey): "↓",
            function(NSLeftArrowFunctionKey): "←", function(NSRightArrowFunctionKey): "→",
            function(NSHomeFunctionKey): "↖", function(NSEndFunctionKey): "↘",
            function(NSPageUpFunctionKey): "⇞", function(NSPageDownFunctionKey): "⇟",
            function(NSDeleteFunctionKey): "⌦"
        ][key] ?? key.uppercased()
    }

    static func specialKey(_ value: Int) -> String? {
        if let index = functionKeyCodes.firstIndex(of: value) { return function(NSF1FunctionKey + index) }
        return [
            kVK_Return: "\r", kVK_ANSI_KeypadEnter: "\u{3}", kVK_Tab: "\t", kVK_Delete: "\u{8}",
            kVK_Escape: "\u{1b}", kVK_Space: " ", kVK_ForwardDelete: function(NSDeleteFunctionKey),
            kVK_LeftArrow: function(NSLeftArrowFunctionKey), kVK_RightArrow: function(NSRightArrowFunctionKey),
            kVK_UpArrow: function(NSUpArrowFunctionKey), kVK_DownArrow: function(NSDownArrowFunctionKey),
            kVK_Home: function(NSHomeFunctionKey), kVK_End: function(NSEndFunctionKey),
            kVK_PageUp: function(NSPageUpFunctionKey), kVK_PageDown: function(NSPageDownFunctionKey),
            kVK_ANSI_KeypadClear: function(NSClearLineFunctionKey)
        ][value]
    }

    private static let functionKeyCodes = [
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
        kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20
    ]

    private static func function(_ code: Int) -> String { String(UnicodeScalar(code)!) }

    private static func glyphKey(_ glyph: Int) -> String? {
        switch glyph {
        case kMenuF1Glyph...kMenuF12Glyph: return function(NSF1FunctionKey + glyph - kMenuF1Glyph)
        case kMenuF13Glyph...kMenuF15Glyph: return function(NSF13FunctionKey + glyph - kMenuF13Glyph)
        case kMenuF16Glyph...kMenuF19Glyph: return function(NSF16FunctionKey + glyph - kMenuF16Glyph)
        default:
            return [
                kMenuTabRightGlyph: "\t", kMenuTabLeftGlyph: "\u{19}", kMenuReturnGlyph: "\r",
                kMenuReturnR2LGlyph: "\r", kMenuEnterGlyph: "\u{3}", kMenuEscapeGlyph: "\u{1b}",
                kMenuDeleteLeftGlyph: "\u{8}", kMenuDeleteRightGlyph: function(NSDeleteFunctionKey),
                kMenuLeftArrowGlyph: function(NSLeftArrowFunctionKey),
                kMenuRightArrowGlyph: function(NSRightArrowFunctionKey),
                kMenuUpArrowGlyph: function(NSUpArrowFunctionKey), kMenuDownArrowGlyph: function(NSDownArrowFunctionKey),
                kMenuPageUpGlyph: function(NSPageUpFunctionKey), kMenuPageDownGlyph: function(NSPageDownFunctionKey),
                kMenuNorthwestArrowGlyph: function(NSHomeFunctionKey),
                kMenuSoutheastArrowGlyph: function(NSEndFunctionKey), kMenuClearGlyph: function(NSClearLineFunctionKey)
            ][glyph]
        }
    }
}
