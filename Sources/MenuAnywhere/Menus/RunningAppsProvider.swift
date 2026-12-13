import AppKit

enum RunningAppsProvider {
    static func applications() -> [NSRunningApplication] {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        return ordered(NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isTerminated && $0.processIdentifier != ownPID
        }, name: { $0.localizedName ?? "" }, pid: \.processIdentifier)
    }

    static func ordered<App>(_ apps: [App], name: (App) -> String, pid: (App) -> pid_t) -> [App] {
        apps.sorted { first, second in
            let order = name(first).localizedStandardCompare(name(second))
            return order == .orderedSame ? pid(first) < pid(second) : order == .orderedAscending
        }
    }
}
