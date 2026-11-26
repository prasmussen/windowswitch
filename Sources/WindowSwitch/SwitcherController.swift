import AppKit
import Carbon.HIToolbox
import SwiftUI

@MainActor
final class SwitcherController {
    private let model = SwitcherModel()
    private let panel: NSPanel
    private var hotKeys: [HotKey] = []
    private var escapeHotKey: HotKey?
    private var modifierMonitors: [Any] = []

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.contentView = NSHostingView(rootView: SwitcherView(model: model) { [weak self] index in
            self?.model.selectedIndex = index
            self?.commit()
        })

        hotKeys = [
            HotKey(keyCode: kVK_Tab, modifiers: optionKey) { [weak self] in self?.step(1) },
            HotKey(keyCode: kVK_Tab, modifiers: optionKey | shiftKey) { [weak self] in self?.step(-1) },
        ]

        let onFlagsChanged: (NSEvent) -> Void = { [weak self] event in
            MainActor.assumeIsolated {
                if !event.modifierFlags.contains(.option) { self?.commit() }
            }
        }
        modifierMonitors = [
            NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged, handler: onFlagsChanged) as Any,
            NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { onFlagsChanged($0); return $0 } as Any,
        ]
    }

    private var isShowing: Bool { panel.isVisible }

    private func step(_ delta: Int) {
        guard isShowing else { return show(stepping: delta) }
        let count = model.windows.count
        model.selectedIndex = (model.selectedIndex + delta + count) % count
    }

    private func show(stepping delta: Int) {
        let windows = WindowList.current()
        guard !windows.isEmpty else { return }
        model.windows = windows
        model.selectedIndex = delta > 0 ? min(1, windows.count - 1) : windows.count - 1

        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        let size = SwitcherLayout.size(forRowCount: windows.count)
        if let visible = screen?.visibleFrame {
            panel.setFrame(NSRect(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2,
                                  width: size.width, height: size.height), display: true)
        }
        panel.orderFrontRegardless()
        escapeHotKey = HotKey(keyCode: kVK_Escape, modifiers: optionKey) { [weak self] in self?.dismiss() }

        if !NSEvent.modifierFlags.contains(.option) { commit() }
    }

    private func commit() {
        guard isShowing else { return }
        let selected = model.windows.indices.contains(model.selectedIndex) ? model.windows[model.selectedIndex] : nil
        dismiss()
        if let selected { WindowList.focus(selected) }
    }

    private func dismiss() {
        panel.orderOut(nil)
        escapeHotKey?.unregister()
        escapeHotKey = nil
        model.windows = []
    }
}
