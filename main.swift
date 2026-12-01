// Tries to move every visible window of every other app to a random on-screen position using the
// Accessibility API, from inside the App Sandbox, and reports the outcome per app in an alert.
import Cocoa

func finish(_ message: String, success: Bool) -> Never {
    NSApplication.shared.setActivationPolicy(.accessory)
    NSApp.activate(ignoringOtherApps: true)
    let alert = NSAlert()
    alert.alertStyle = success ? .informational : .critical
    alert.messageText = success ? "Moved at least one window" : "Couldn't move any windows"
    alert.informativeText = message
    alert.runModal()
    exit(success ? 0 : 1)
}

let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
let trusted = AXIsProcessTrustedWithOptions(prompt)

// Every app (other than us) that owns a normal, on-screen window, in front-to-back order.
let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
var apps: [(pid: pid_t, name: String)] = []
for info in windowList where info[kCGWindowLayer as String] as? Int == 0 {
    guard let pid = info[kCGWindowOwnerPID as String] as? pid_t, pid != getpid(), !apps.contains(where: { $0.pid == pid }) else { continue }
    apps.append((pid, info[kCGWindowOwnerName as String] as? String ?? "pid \(pid)"))
}
guard !apps.isEmpty else { finish("No visible windows found.", success: false) }

let screen = NSScreen.main!.visibleFrame
var report: [String] = []
var movedAny = false
for app in apps {
    var windows: CFTypeRef?
    let readErr = AXUIElementCopyAttributeValue(AXUIElementCreateApplication(app.pid), kAXWindowsAttribute as CFString, &windows)
    guard readErr == .success, let windows = windows as? [AXUIElement] else {
        report.append("\(app.name): reading windows failed, AXError \(readErr.rawValue)")
        continue
    }
    let errors = windows.map { window -> AXError in
        var point = CGPoint(x: .random(in: 0...screen.width / 2), y: .random(in: 0...screen.height / 2))
        return AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &point)!)
    }
    let moved = errors.filter { $0 == .success }.count
    movedAny = movedAny || moved > 0
    let failures = Set(errors.filter { $0 != .success }.map { "\($0.rawValue)" }).sorted()
    report.append("\(app.name): moved \(moved) of \(windows.count)" + (failures.isEmpty ? "" : ", AXError \(failures.joined(separator: ", "))"))
}
finish("Accessibility trusted: \(trusted)\n\n" + report.joined(separator: "\n"), success: movedAny)
