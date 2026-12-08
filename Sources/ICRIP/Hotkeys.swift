import Carbon
import Foundation

@MainActor final class Hotkeys {
    private var refs: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    var onAction: ((UInt32) -> Void)?

    func register() -> [String] {
        let callback: EventHandlerUPP = { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                                           MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard status == noErr else { return status }
            let owner = Unmanaged<Hotkeys>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { owner.onAction?(id.id) }
            return noErr
        }
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), callback, 1, &event, Unmanaged.passUnretained(self).toOpaque(), &handler)
        let keys: [(UInt32, Int, String)] = [
            (1, kVK_ANSI_Quote, "⌘⇧'"), (2, kVK_ANSI_Semicolon, "⌘⇧;"),
            (3, kVK_ANSI_L, "⌘⇧L"), (4, kVK_ANSI_Backslash, "⌘⇧\\"),
            (5, kVK_LeftArrow, "⌘⇧←"), (6, kVK_RightArrow, "⌘⇧→"),
            (7, kVK_UpArrow, "⌘⇧↑"), (8, kVK_DownArrow, "⌘⇧↓"),
            (9, kVK_ANSI_Comma, "⌘⇧,"), (10, kVK_Escape, "⌘⇧Esc"),
            (15, kVK_ANSI_D, "⌘⇧D")
        ]
        var failures: [String] = []
        for (id, code, name) in keys {
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(UInt32(code), UInt32(cmdKey | shiftKey),
                                            EventHotKeyID(signature: 0x49435250, id: id), GetApplicationEventTarget(), 0, &ref)
            if status == noErr, let ref { refs.append(ref) } else { failures.append(name) }
        }
        for (id, code, modifiers, name) in [
            (UInt32(11), kVK_UpArrow, cmdKey | optionKey, "⌘⌥↑"),
            (UInt32(12), kVK_DownArrow, cmdKey | optionKey, "⌘⌥↓"),
            (UInt32(13), kVK_UpArrow, cmdKey | optionKey | shiftKey, "⌘⌥⇧↑"),
            (UInt32(14), kVK_DownArrow, cmdKey | optionKey | shiftKey, "⌘⌥⇧↓")
        ] {
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(UInt32(code), UInt32(modifiers),
                                            EventHotKeyID(signature: 0x49435250, id: id), GetApplicationEventTarget(), 0, &ref)
            if status == noErr, let ref { refs.append(ref) } else { failures.append(name) }
        }
        return failures
    }

    func unregister() {
        refs.forEach { UnregisterEventHotKey($0) }; refs.removeAll()
        if let handler { RemoveEventHandler(handler) }; handler = nil
    }
}
