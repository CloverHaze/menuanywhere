import AppKit

struct RecordedShortcut: Codable, Equatable {
    let keyCode: UInt32
    let modifierBits: UInt
    let key: String

    var flags: NSEvent.ModifierFlags { .init(rawValue: modifierBits) }
    var label: String { MenuShortcut.symbol(flags) + MenuShortcut.label(for: key) }
    func matches(_ other: Self?) -> Bool {
        keyCode == other?.keyCode && modifierBits == other?.modifierBits
    }
}

enum MenuAppearance: String, Codable, CaseIterable {
    case system = "Default", light = "Light", dark = "Dark"

    var appKit: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

enum SubmenuDelay: String, Codable, CaseIterable {
    case instant = "Immediate", standard = "Standard", relaxed = "Relaxed"

    var seconds: TimeInterval {
        switch self {
        case .instant, .standard: return 0
        case .relaxed: return 0.45
        }
    }
}

struct SettingsValues: Codable, Equatable {
    var mouseEnabled = true
    var mouseModifier: ModifierSpec = .command
    var frontShortcut: RecordedShortcut?
    var allShortcut: RecordedShortcut?
    var hiddenMenus = ""
    var hideDisabled = false
    var showAlternates = false
    var appleLast = true
    var showAccessoryMenus = false
    var textSize: Int?
    var appearance: MenuAppearance = .system
    var showShortcuts = true
    var showStatusItem = true
    var submenuDelay: SubmenuDelay = .standard
    var autoCheckUpdates = true
    var lastUpdateCheck: Date?
}

final class Settings {
    private let defaults: UserDefaults
    private let key = "MenuAnywhereSettings"
    var didChange: ((SettingsValues, SettingsValues) -> Void)?

    private(set) var values: SettingsValues {
        didSet {
            guard oldValue != values else { return }
            defaults.set(try? JSONEncoder().encode(values), forKey: key)
            didChange?(oldValue, values)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        values = defaults.data(forKey: key)
            .flatMap { try? JSONDecoder().decode(SettingsValues.self, from: $0) } ?? SettingsValues()
    }

    func set<Value>(_ keyPath: WritableKeyPath<SettingsValues, Value>, _ value: Value) {
        values[keyPath: keyPath] = value
    }

    func reset() { values = SettingsValues() }
}
