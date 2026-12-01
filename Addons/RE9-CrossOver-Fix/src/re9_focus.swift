import Cocoa
import CoreGraphics
import Foundation

private func hideCrossOverHelpers() {
    for app in NSWorkspace.shared.runningApplications {
        if app.bundleIdentifier == "com.codeweavers.CrossOver" ||
            (app.localizedName?.contains("Menu Helper") == true) {
            app.hide()
        }
    }
}

private func findGameWindow() -> (pid: pid_t, bounds: CGRect)? {
    guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
        return nil
    }
    for info in list {
        guard let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
              let pid = info[kCGWindowOwnerPID as String] as? pid_t,
              let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
              let bounds = CGRect(dictionaryRepresentation: boundsDict),
              bounds.width >= 640, bounds.height >= 480 else {
            continue
        }
        let owner = (info[kCGWindowOwnerName as String] as? String ?? "").lowercased()
        let title = (info[kCGWindowName as String] as? String ?? "").lowercased()
        let isRE9 = owner.contains("re9")
            || owner.contains("resident evil")
            || title.contains("resident evil")
            || title.contains("re9")
            || (owner.contains("wine") && !title.isEmpty)
        if isRE9 {
            return (pid, bounds)
        }
    }
    return nil
}

private func focusAndNudge(pid: pid_t, bounds: CGRect) {
    if let app = NSRunningApplication(processIdentifier: pid) {
        if #available(macOS 14.0, *) {
            app.activate(options: .activateAllWindows)
        } else {
            app.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
        }
    }
    hideCrossOverHelpers()

    let center = CGPoint(x: bounds.midX, y: bounds.midY)
    CGWarpMouseCursorPosition(center)

    if let down = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: center, mouseButton: .left),
       let up = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: center, mouseButton: .left) {
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    let nudged = CGPoint(x: center.x + 1, y: center.y)
    if let move = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: nudged, mouseButton: .left) {
        move.post(tap: .cghidEventTap)
    }
}

for _ in 0..<60 {
    usleep(1_000_000)
    hideCrossOverHelpers()

    if let match = findGameWindow() {
        focusAndNudge(pid: match.pid, bounds: match.bounds)
        for _ in 0..<3 {
            usleep(1_000_000)
            hideCrossOverHelpers()
        }
        exit(0)
    }
}
