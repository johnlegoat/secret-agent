// Checks that a synthesized fn flagsChanged reaches an HID-level event tap with the fn flag.
// The test events are tagged and swallowed by our head-inserted tap, so other apps
// (Handy) never see them. Needs Accessibility permission for the running terminal.
// Run: swiftc Tests/fntap.swift -o build/fntap && build/fntap
import CoreGraphics
import Foundation

let magic: Int64 = 0x5EC12E7
var seen: [(CGEventType, Int64, CGEventFlags)] = []

let callback: CGEventTapCallBack = { _, type, event, _ in
    guard event.getIntegerValueField(.eventSourceUserData) == magic else {
        return Unmanaged.passUnretained(event)
    }
    seen.append((type, event.getIntegerValueField(.keyboardEventKeycode), event.flags))
    return nil  // swallow our own test events
}

let mask = CGEventMask(1 << CGEventType.flagsChanged.rawValue)
guard let tap = CGEvent.tapCreate(tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap,
                                  eventsOfInterest: mask, callback: callback, userInfo: nil) else {
    print("SKIP: cannot create event tap (Accessibility not granted)")
    exit(0)
}
let src = CFMachPortCreateRunLoopSource(nil, tap, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)

let source = CGEventSource(stateID: .hidSystemState)!
source.userData = magic
for down in [true, false] {
    let e = CGEvent(keyboardEventSource: source, virtualKey: 63, keyDown: down)!
    e.type = .flagsChanged
    e.flags = down ? .maskSecondaryFn : []
    e.post(tap: .cghidEventTap)
}
RunLoop.current.run(until: Date().addingTimeInterval(0.5))

for (type, code, flags) in seen {
    print("type=\(type.rawValue) keycode=\(code) fn=\(flags.contains(.maskSecondaryFn)) flags=0x\(String(flags.rawValue, radix: 16))")
}
let ok = seen.count == 2 && seen[0].1 == 63 && seen[0].2.contains(.maskSecondaryFn) && !seen[1].2.contains(.maskSecondaryFn)
print(ok ? "PASS: fn down/up seen with correct flags" : "FAIL: got \(seen.count) events")
