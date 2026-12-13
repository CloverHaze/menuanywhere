import AppKit

enum PopupKind { case frontmost, allApps }

enum ModifierSpec: String, Codable, CaseIterable {
    case command, option, control, shift, commandOption, commandControl, optionControl
    case commandOptionControl

    var flags: NSEvent.ModifierFlags {
        switch self {
        case .command: return .command
        case .option: return .option
        case .control: return .control
        case .shift: return .shift
        case .commandOption: return [.command, .option]
        case .commandControl: return [.command, .control]
        case .optionControl: return [.option, .control]
        case .commandOptionControl: return [.command, .option, .control]
        }
    }

    var label: String { MenuShortcut.symbol(flags) }
    static let relevantFlags: NSEvent.ModifierFlags = [.command, .option, .control, .shift]

    func popup(for incoming: NSEvent.ModifierFlags) -> PopupKind? {
        let held = incoming.intersection(Self.relevantFlags)
        if held == flags { return .frontmost }
        // Shift by itself cannot be combined with a second Shift modifier.
        if self != .shift, held == flags.union(.shift) { return .allApps }
        return nil
    }
}
