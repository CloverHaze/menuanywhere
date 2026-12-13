import AppKit
import ServiceManagement

enum LaunchAtLogin {
    static var needsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    static var enabled: Bool {
        let status = SMAppService.mainApp.status
        return status == .enabled || status == .requiresApproval
    }

    static func setEnabled(_ enabled: Bool) {
        do {
            let service = SMAppService.mainApp
            if enabled {
                if !Self.enabled { try service.register() }
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } else if Self.enabled {
                try service.unregister()
            }
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
