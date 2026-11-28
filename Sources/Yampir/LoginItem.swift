import AppKit
import ServiceManagement

/// "Open at Login", through macOS's own login items (System Settings → General → Login Items).
@MainActor
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func toggle() {
        do {
            if isEnabled { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't change Open at Login"
            alert.informativeText = "You can add Yampir yourself in System Settings → General → Login Items.\n\n\(error.localizedDescription)"
            alert.runModal()
        }
    }
}
