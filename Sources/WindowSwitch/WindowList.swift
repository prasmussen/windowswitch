import AppKit
import ApplicationServices

// Private but long-stable API mapping an AX window to its CGWindowID.
@_silgen_name("_AXUIElementGetWindow")
private func _AXUIElementGetWindow(_ element: AXUIElement, _ id: UnsafeMutablePointer<CGWindowID>) -> AXError

struct SwitchableWindow: Identifiable {
    let id: CGWindowID
    let element: AXUIElement
    let app: NSRunningApplication
    let title: String
    let isMinimized: Bool

    var displayTitle: String { title.isEmpty ? (app.localizedName ?? "Untitled") : title }
}

enum WindowList {
    static func current() -> [SwitchableWindow] {
        let zOrder = frontToBackWindowRanks()
        let windows = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.processIdentifier != getpid() }
            .flatMap(standardWindows)
        return windows.sorted { lhs, rhs in
            if lhs.isMinimized != rhs.isMinimized { return rhs.isMinimized }
            return (zOrder[lhs.id] ?? .max) < (zOrder[rhs.id] ?? .max)
        }
    }

    static func focus(_ window: SwitchableWindow) {
        if window.isMinimized {
            AXUIElementSetAttributeValue(window.element, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
        }
        if window.app.isHidden { window.app.unhide() }
        let axApp = AXUIElementCreateApplication(window.app.processIdentifier)
        AXUIElementSetAttributeValue(axApp, kAXFrontmostAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(window.element, kAXRaiseAction as CFString)
        AXUIElementSetAttributeValue(window.element, kAXMainAttribute as CFString, kCFBooleanTrue)
        window.app.activate()
    }

    private static func standardWindows(of app: NSRunningApplication) -> [SwitchableWindow] {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(axApp, 0.15)
        guard let axWindows: [AXUIElement] = attribute(axApp, kAXWindowsAttribute) else { return [] }
        return axWindows.compactMap { element in
            guard (attribute(element, kAXSubroleAttribute) as String?) == kAXStandardWindowSubrole else { return nil }
            var windowID: CGWindowID = 0
            guard _AXUIElementGetWindow(element, &windowID) == .success else { return nil }
            return SwitchableWindow(
                id: windowID,
                element: element,
                app: app,
                title: attribute(element, kAXTitleAttribute) ?? "",
                isMinimized: attribute(element, kAXMinimizedAttribute) ?? false
            )
        }
    }

    private static func frontToBackWindowRanks() -> [CGWindowID: Int] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let info = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
        let ids = info
            .filter { ($0[kCGWindowLayer as String] as? Int) == 0 }
            .compactMap { $0[kCGWindowNumber as String] as? CGWindowID }
        return Dictionary(ids.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private static func attribute<T>(_ element: AXUIElement, _ name: String) -> T? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value as? T
    }
}
