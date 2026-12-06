import AppKit

final class LogicShortcut: NSObject, NSApplicationDelegate {
    let logicURL = URL(fileURLWithPath: "/Applications/Logic Pro.app")
    let helperURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Applications/Logic Auto OK.app")

    func applicationDidFinishLaunching(_ notification: Notification) {
        let alreadyRunning = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.logic10")
            .contains { !$0.isTerminated }
        if alreadyRunning {
            openLogic()
            return
        }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        NSWorkspace.shared.openApplication(at: helperURL, configuration: config) { _, _ in
            DispatchQueue.main.async { self.openLogic() }
        }
    }

    func openLogic() {
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.openApplication(at: logicURL, configuration: config) { _, error in
            DispatchQueue.main.async {
                if let error = error {
                    let alert = NSAlert()
                    alert.messageText = "Logic Pro could not be opened"
                    alert.informativeText = error.localizedDescription
                    alert.runModal()
                }
                NSApp.terminate(nil)
            }
        }
    }
}

let app = NSApplication.shared
let shortcut = LogicShortcut()
app.delegate = shortcut
app.setActivationPolicy(.accessory)
app.run()
