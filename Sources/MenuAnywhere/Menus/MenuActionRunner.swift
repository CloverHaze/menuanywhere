import AppKit

struct MenuActionRunner {
    let source: MenuSource

    func run(_ reference: MenuReference, in app: NSRunningApplication?, background: Bool) {
        source.press(reference) { result in
            guard result, background, let app else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                guard !app.isTerminated, !app.isHidden else { return }
                Self.activate(app)
            }
        }
    }

    static func activate(_ app: NSRunningApplication) {
        if #available(macOS 14, *) {
            app.activate()
        } else {
            app.activate(options: .activateIgnoringOtherApps)
        }
    }
}
