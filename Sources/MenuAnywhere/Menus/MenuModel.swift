import AppKit

protocol MenuReference {}
protocol MenuReading {
    func topLevel(pid: pid_t) -> [MenuNode]
    func children(of reference: MenuReference) -> [MenuNode]
    func press(_ reference: MenuReference) -> Bool
}

struct MenuNode {
    enum Kind { case command, submenu, separator }
    enum Mark { case none, checked, mixed }

    var title: String
    var kind: Kind = .command
    var enabled = true
    var mark: Mark = .none
    var shortcut: MenuShortcut?
    var reference: MenuReference?
    var isAlternate = false
    var isApple = false

    static var separator: Self { Self(title: "", kind: .separator) }
}

enum MenuOrdering {
    static func hiddenNames(_ text: String) -> Set<String> {
        Set(text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty })
    }

    static func filtered(_ nodes: [MenuNode], hideDisabled: Bool, showAlternates: Bool) -> [MenuNode] {
        var results: [MenuNode] = []
        for node in nodes where (showAlternates || !node.isAlternate) && (!hideDisabled || node.enabled) {
            if node.kind == .separator, results.last?.kind == .separator || results.isEmpty { continue }
            results.append(node)
        }
        if results.last?.kind == .separator { results.removeLast() }
        return results
    }

    static func topLevel(_ nodes: [MenuNode], hidden: Set<String>, appleLast: Bool) -> [MenuNode] {
        let visible = nodes.filter { !hidden.contains($0.title.lowercased()) }
        let app = visible.filter { !$0.isApple }
        guard let apple = visible.first(where: \.isApple) else { return app }
        guard !app.isEmpty else { return [apple] }
        return appleLast ? app + [.separator, apple] : [apple, .separator] + app
    }
}
