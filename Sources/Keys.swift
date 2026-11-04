import CoreGraphics

/// A key secret-agent can hold down or tap.
struct Key {
    let id: String
    let title: String
    let code: CGKeyCode
    let flags: CGEventFlags  // modifier flags carried by the event while the key is down
    let isModifier: Bool     // modifiers are sent as flagsChanged events

    static let holdPresets: [Key] = [
        Key(id: "fn", title: "fn", code: 63, flags: .maskSecondaryFn, isModifier: true),
        // Raw values add the device-dependent right-side bits (NX_DEVICER*KEYMASK).
        Key(id: "ropt", title: "Right ⌥", code: 61, flags: CGEventFlags(rawValue: CGEventFlags.maskAlternate.rawValue | 0x40), isModifier: true),
        Key(id: "rcmd", title: "Right ⌘", code: 54, flags: CGEventFlags(rawValue: CGEventFlags.maskCommand.rawValue | 0x10), isModifier: true),
        Key(id: "rctl", title: "Right ⌃", code: 62, flags: CGEventFlags(rawValue: CGEventFlags.maskControl.rawValue | 0x2000), isModifier: true),
        Key(id: "f18", title: "F18", code: 79, flags: [], isModifier: false),
        Key(id: "f19", title: "F19", code: 80, flags: [], isModifier: false),
    ]
}

/// Posts synthetic key events. Needs Accessibility permission.
enum Keys {
    private static let source = CGEventSource(stateID: .hidSystemState)

    static func down(_ key: Key) { post(key, down: true) }
    static func up(_ key: Key) { post(key, down: false) }

    private static func post(_ key: Key, down: Bool) {
        guard let event = CGEvent(keyboardEventSource: source, virtualKey: key.code, keyDown: down) else { return }
        if key.isModifier {
            event.type = .flagsChanged
            event.flags = down ? key.flags : []
        } else {
            event.flags = key.flags
        }
        event.post(tap: .cghidEventTap)
    }
}
