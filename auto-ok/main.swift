import AppKit
import ApplicationServices

func isActiveTrialReminder(_ text: String) -> Bool {
    let compact = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    let pattern = #"^Logic Pro Trial will expire after ([1-9][0-9]*) days?\. To use the trial version of Logic Pro, click OK\. To purchase Logic Pro from the Mac App Store, click Buy\.$"#
    return compact.range(of: pattern, options: .regularExpression) != nil
}

if CommandLine.arguments.contains("--self-test") {
    let valid = "Logic Pro Trial will expire after 38 days. To use the trial version of Logic Pro, click OK. To purchase Logic Pro from the Mac App Store, click Buy."
    let checks = [
        isActiveTrialReminder(valid),
        isActiveTrialReminder(valid.replacingOccurrences(of: "38 days", with: "1 day")),
        isActiveTrialReminder(valid.replacingOccurrences(of: ". To", with: ".\n\nTo")),
        !isActiveTrialReminder(valid.replacingOccurrences(of: "38 days", with: "0 days")),
        !isActiveTrialReminder("Your trial has expired. Buy Logic Pro. OK"),
        !isActiveTrialReminder("Do you want to save this project? OK"),
        !isActiveTrialReminder(valid + " Additional terms"),
        !isActiveTrialReminder("License Agreement. I agree. OK")
    ]
    guard checks.allSatisfy({ $0 }) else { fatalError("Reminder matching failed") }
    print("Passed \(checks.count) reminder matching checks.")
    exit(0)
}

func axValue(_ element: AXUIElement, _ attribute: CFString) -> CFTypeRef? {
    var result: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, attribute, &result) == .success else { return nil }
    return result
}

final class ReminderHelper: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var timer: Timer?
    var deadline = Date.distantPast
    var currentPID: pid_t = 0
    var setupWindow: NSWindow?
    var setupLabel: NSTextField?
    var permissionTimer: Timer?
    let bundleID = "com.apple.logic10"

    func applicationDidFinishLaunching(_ notification: Notification) {
        // A second launch must never create two independent clickers.
        let ownID = Bundle.main.bundleIdentifier!
        if NSRunningApplication.runningApplications(withBundleIdentifier: ownID).contains(where: { $0.processIdentifier != getpid() }) {
            NSApp.terminate(nil)
            return
        }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "checkmark.bubble", accessibilityDescription: "Logic Auto OK")
        let menu = NSMenu()
        let heading = NSMenuItem(title: "Logic Auto OK", action: nil, keyEquivalent: "")
        heading.isEnabled = false
        menu.addItem(heading)
        menu.addItem(NSMenuItem(title: "Permission and status…", action: #selector(showSetup), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))
        for item in menu.items { item.target = self }
        statusItem.menu = menu
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appChanged(_:)), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appChanged(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        if !AXIsProcessTrusted() { showSetup() }
        watchCurrentLogic()
    }

    @objc func appChanged(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.bundleIdentifier == bundleID else { return }
        watch(app)
    }

    func watchCurrentLogic() {
        if let logic = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first { watch(logic) }
    }

    func watch(_ app: NSRunningApplication) {
        currentPID = app.processIdentifier
        deadline = Date().addingTimeInterval(120)
        timer?.invalidate()
        checkReminder()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.checkReminder() }
    }

    func checkReminder() {
        guard Date() < deadline, let running = NSRunningApplication(processIdentifier: currentPID), !running.isTerminated else {
            timer?.invalidate(); timer = nil
            return
        }
        guard running.bundleIdentifier == bundleID, AXIsProcessTrusted() else { return }
        let app = AXUIElementCreateApplication(currentPID)
        AXUIElementSetMessagingTimeout(app, 0.3)
        guard let windows = axValue(app, kAXWindowsAttribute as CFString) as? [AXUIElement] else { return }
        for window in windows {
            let role = axValue(window, kAXRoleAttribute as CFString) as? String ?? ""
            let subrole = axValue(window, kAXSubroleAttribute as CFString) as? String ?? ""
            // Never traverse a project window, file dialog, or plugin window.
            guard role == "AXDialog" || subrole == "AXDialog" || subrole == "AXSystemDialog" else { continue }
            var queue: [(AXUIElement, Int)] = [(window, 0)]
            var texts: [String] = []
            var buttons: [AXUIElement] = []
            var visited = 0
            while !queue.isEmpty && visited < 100 {
                let (item, depth) = queue.removeFirst()
                visited += 1
                let itemRole = axValue(item, kAXRoleAttribute as CFString) as? String ?? ""
                if itemRole == "AXStaticText", let text = axValue(item, kAXValueAttribute as CFString) as? String { texts.append(text) }
                if itemRole == "AXButton", axValue(item, kAXTitleAttribute as CFString) as? String == "OK" { buttons.append(item) }
                if depth < 6, let children = axValue(item, kAXChildrenAttribute as CFString) as? [AXUIElement] {
                    queue.append(contentsOf: children.map { ($0, depth + 1) })
                }
            }
            guard buttons.count == 1, isActiveTrialReminder(texts.joined(separator: " ")) else { continue }
            if AXUIElementPerformAction(buttons[0], kAXPressAction as CFString) == .success {
                timer?.invalidate(); timer = nil
                return
            }
        }
    }

    @objc func showSetup() {
        if setupWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 470, height: 230), styleMask: [.titled, .closable], backing: .buffered, defer: false)
            window.title = "Logic Auto OK"
            window.isReleasedWhenClosed = false
            let label = NSTextField(wrappingLabelWithString: "")
            label.frame = NSRect(x: 24, y: 100, width: 422, height: 100)
            window.contentView?.addSubview(label)
            setupLabel = label
            let button = NSButton(title: "Open Accessibility Settings", target: self, action: #selector(openSettings))
            button.frame = NSRect(x: 24, y: 42, width: 260, height: 34)
            window.contentView?.addSubview(button)
            let close = NSButton(title: "Done", target: self, action: #selector(closeSetup))
            close.frame = NSRect(x: 345, y: 42, width: 100, height: 34)
            window.contentView?.addSubview(close)
            setupWindow = window
        }
        updateStatus()
        setupWindow?.center()
        setupWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        permissionTimer?.invalidate()
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.updateStatus() }
    }

    func updateStatus() {
        setupLabel?.stringValue = AXIsProcessTrusted()
            ? "Ready. When Logic Pro opens, this helper clicks OK only on the exact active-trial reminder. It does not change the trial expiration."
            : "Enable Logic Auto OK in Privacy & Security → Accessibility. It will click OK only on Logic Pro’s active-trial startup reminder. Your trial expires normally."
    }

    @objc func openSettings() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    @objc func closeSetup() { setupWindow?.close(); permissionTimer?.invalidate(); permissionTimer = nil; watchCurrentLogic() }
    @objc func quit() { NSApp.terminate(nil) }
}

let application = NSApplication.shared
let delegate = ReminderHelper()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
