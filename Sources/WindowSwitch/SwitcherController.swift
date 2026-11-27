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
    private var repeatTimer: Timer?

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

        hotKeys = Self.keysAboveTab.flatMap { keyCode in [
            HotKey(keyCode: keyCode, modifiers: cmdKey, onRelease: { [weak self] in self?.stopRepeating() }) { [weak self] in
                self?.pressStep(1)
            },
            HotKey(keyCode: keyCode, modifiers: cmdKey | shiftKey, onRelease: { [weak self] in self?.stopRepeating() }) { [weak self] in
                self?.pressStep(-1)
            },
        ] }

        let onFlagsChanged: (NSEvent) -> Void = { [weak self] event in
            MainActor.assumeIsolated {
                if !event.modifierFlags.contains(.command) { self?.commit() }
            }
        }
        modifierMonitors = [
            NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged, handler: onFlagsChanged) as Any,
            NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { onFlagsChanged($0); return $0 } as Any,
        ]
    }

    // The key left of 1 is ISO_Section on ISO keyboards and ANSI_Grave on ANSI; the reported keyboard type is unreliable.
    private static let keysAboveTab = [kVK_ISO_Section, kVK_ANSI_Grave]

    private var isShowing: Bool { panel.isVisible }

    private func pressStep(_ delta: Int) {
        step(delta, wraps: true)
        startRepeating(delta)
    }

    private func step(_ delta: Int, wraps: Bool) {
        guard isShowing else { return show(stepping: delta) }
        let count = model.windows.count
        let next = model.selectedIndex + delta
        model.selectedIndex = wraps ? (next + count) % count : min(max(next, 0), count - 1)
    }

    private func startRepeating(_ delta: Int) {
        stopRepeating()
        guard isShowing else { return }
        repeatTimer = Timer.scheduledTimer(withTimeInterval: NSEvent.keyRepeatDelay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.repeatTimer = Timer.scheduledTimer(withTimeInterval: NSEvent.keyRepeatInterval, repeats: true) { _ in
                    MainActor.assumeIsolated { self?.step(delta, wraps: false) }
                }
            }
        }
    }

    private func stopRepeating() {
        repeatTimer?.invalidate()
        repeatTimer = nil
    }

    private func show(stepping delta: Int) {
        let windows = WindowList.current()
        guard !windows.isEmpty else { return }
        model.windows = windows
        model.selectedIndex = delta > 0 ? min(1, windows.count - 1) : windows.count - 1

        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        if let visible = screen?.visibleFrame {
            let size = SwitcherLayout.size(forRowCount: windows.count, maxHeight: visible.height)
            panel.setFrame(NSRect(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2,
                                  width: size.width, height: size.height), display: true)
        }
        panel.orderFrontRegardless()
        escapeHotKey = HotKey(keyCode: kVK_Escape, modifiers: cmdKey) { [weak self] in self?.dismiss() }

        if !NSEvent.modifierFlags.contains(.command) { commit() }
    }

    private func commit() {
        guard isShowing else { return }
        let selected = model.windows.indices.contains(model.selectedIndex) ? model.windows[model.selectedIndex] : nil
        dismiss()
        if let selected { WindowList.focus(selected) }
    }

    private func dismiss() {
        stopRepeating()
        panel.orderOut(nil)
        escapeHotKey?.unregister()
        escapeHotKey = nil
        model.windows = []
    }
}
