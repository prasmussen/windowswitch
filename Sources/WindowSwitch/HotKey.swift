import Carbon.HIToolbox

@MainActor
final class HotKey {
    private struct Handlers {
        let onPress: () -> Void
        let onRelease: (() -> Void)?
    }

    private static var handlers: [UInt32: Handlers] = [:]
    private static var nextID: UInt32 = 1
    private static var isEventHandlerInstalled = false

    private let id: UInt32
    private var ref: EventHotKeyRef?

    init(keyCode: Int, modifiers: Int, onRelease: (() -> Void)? = nil, onPress: @escaping () -> Void) {
        HotKey.installEventHandlerIfNeeded()
        id = HotKey.nextID
        HotKey.nextID += 1
        HotKey.handlers[id] = Handlers(onPress: onPress, onRelease: onRelease)
        let hotKeyID = EventHotKeyID(signature: OSType(0x5753_5743), id: id)
        RegisterEventHotKey(UInt32(keyCode), UInt32(modifiers), hotKeyID, GetApplicationEventTarget(), 0, &ref)
    }

    func unregister() {
        if let ref { UnregisterEventHotKey(ref) }
        ref = nil
        HotKey.handlers[id] = nil
    }

    private static func installEventHandlerIfNeeded() {
        guard !isEventHandlerInstalled else { return }
        isEventHandlerInstalled = true
        var specs = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKeyID = EventHotKeyID()
            GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID
            )
            let isRelease = GetEventKind(event) == UInt32(kEventHotKeyReleased)
            MainActor.assumeIsolated {
                guard let handlers = HotKey.handlers[hotKeyID.id] else { return }
                if isRelease { handlers.onRelease?() } else { handlers.onPress() }
            }
            return noErr
        }, specs.count, &specs, nil, nil)
    }
}
