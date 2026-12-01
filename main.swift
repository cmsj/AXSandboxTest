// Tries to move a Finder window to a random on-screen position using the Accessibility API,
// from inside the App Sandbox, and reports the outcome in an alert.
import Cocoa

func finish(_ message: String, success: Bool) -> Never {
    NSApplication.shared.setActivationPolicy(.accessory)
    NSApp.activate(ignoringOtherApps: true)
    let alert = NSAlert()
    alert.alertStyle = success ? .informational : .critical
    alert.messageText = success ? "Window moved" : "Couldn't move window"
    alert.informativeText = message
    alert.runModal()
    exit(success ? 0 : 1)
}

let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
let trusted = AXIsProcessTrustedWithOptions(prompt)

guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
    finish("Finder is not running.", success: false)
}

var windows: CFTypeRef?
let readErr = AXUIElementCopyAttributeValue(AXUIElementCreateApplication(finder.processIdentifier),
                                            kAXWindowsAttribute as CFString, &windows)
guard readErr == .success else {
    finish("Reading Finder's windows failed with AXError \(readErr.rawValue).\nAccessibility trusted: \(trusted)", success: false)
}
guard let window = (windows as? [AXUIElement])?.first else {
    finish("Finder has no open windows.", success: false)
}

let screen = NSScreen.main!.visibleFrame
var point = CGPoint(x: .random(in: 0...screen.width / 2), y: .random(in: 0...screen.height / 2))
let moveErr = AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &point)!)
guard moveErr == .success else {
    finish("Moving the window failed with AXError \(moveErr.rawValue).\nAccessibility trusted: \(trusted)", success: false)
}
finish("Moved a Finder window to (\(Int(point.x)), \(Int(point.y))).", success: true)
