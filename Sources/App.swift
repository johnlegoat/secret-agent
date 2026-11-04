import AppKit
import ApplicationServices
import CoreMotion
import ServiceManagement

@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static var shared: AppDelegate?

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        shared = delegate
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }

    private let defaults = UserDefaults.standard
    private let motion = Motion()
    private var detector = Detector()
    private var statusItem: NSStatusItem!
    private let statusLine = NSMenuItem(title: "Waiting for AirPods", action: nil, keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Launch at login", action: #selector(toggleLogin), keyEquivalent: "")

    private var connected = false
    private var side = ""
    private var heldKey: Key?
    private var autoRelease: DispatchWorkItem?
    private var t0: Double?

    private static let sensitivities: [(String, Double)] = [("Low", 0.25), ("Medium", 0.17), ("High", 0.12)]

    private var holdKey: Key {
        Key.holdPresets.first { $0.id == defaults.string(forKey: "holdKey") } ?? Key.holdPresets[0]
    }

    private var threshold: Double {
        defaults.object(forKey: "threshold") as? Double ?? 0.17
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        detector.params.threshold = threshold
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        buildMenu()
        refresh()

        let prompt = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(prompt)

        motion.onConnect = { [weak self] in self?.setConnected(true) }
        motion.onDisconnect = { [weak self] in self?.setConnected(false) }
        motion.onSample = { [weak self] m in self?.handle(m) }
        motion.start()
    }

    // MARK: Motion

    private func setConnected(_ value: Bool) {
        connected = value
        if !value {
            releaseHeld()
            detector.reset()
            t0 = nil
            side = ""
        }
        refresh()
    }

    private func handle(_ m: CMDeviceMotion) {
        let s = m.sensorLocation == .headphoneLeft ? "L" : m.sensorLocation == .headphoneRight ? "R" : ""
        if !connected || s != side {
            connected = true
            side = s
            refresh()
        }
        // Rebase timestamps so detector time math stays small.
        let base = t0 ?? m.timestamp
        t0 = base
        let a = m.userAcceleration
        if detector.feed(t: m.timestamp - base, ax: a.x, ay: a.y, az: a.z) {
            toggle()
        }
    }

    // MARK: Gestures

    /// A jolt is either the press (key down) or the release (key up) of a hold.
    private func toggle() {
        if heldKey != nil {
            releaseHeld()
            return
        }
        let key = holdKey
        Keys.down(key)
        heldKey = key
        let work = DispatchWorkItem { [weak self] in self?.releaseHeld() }
        autoRelease = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 60, execute: work)
        refresh()
    }

    private func releaseHeld() {
        autoRelease?.cancel()
        autoRelease = nil
        if let key = heldKey { Keys.up(key) }
        heldKey = nil
        refresh()
    }

    // MARK: Menu

    private func buildMenu() {
        let menu = NSMenu()
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        menu.addItem(.separator())

        menu.addItem(submenu("Key", Key.holdPresets.map { ($0.title, $0.id) }, #selector(pickHoldKey)))
        menu.addItem(submenu("Sensitivity", Self.sensitivities.map { ($0.0, String($0.1)) }, #selector(pickSensitivity)))
        menu.addItem(.separator())

        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(NSMenuItem(title: "Quit secret-agent", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    private func submenu(_ title: String, _ options: [(String, String)], _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for (name, id) in options {
            let option = NSMenuItem(title: name, action: action, keyEquivalent: "")
            option.target = self
            option.representedObject = id
            sub.addItem(option)
        }
        item.submenu = sub
        return item
    }

    @objc private func pickHoldKey(_ sender: NSMenuItem) {
        releaseHeld()
        defaults.set(sender.representedObject as? String, forKey: "holdKey")
        refresh()
    }

    @objc private func pickSensitivity(_ sender: NSMenuItem) {
        guard let value = Double(sender.representedObject as? String ?? "") else { return }
        defaults.set(value, forKey: "threshold")
        detector.params.threshold = value
        refresh()
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("secret-agent: launch at login failed: \(error)")
        }
        refresh()
    }

    private func refresh() {
        if let button = statusItem?.button {
            // The mic shows the key is held, so a missed release is visible at a glance.
            let symbol = heldKey != nil ? "mic.fill" : "airpodspro"
            button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "secret-agent")
            button.appearsDisabled = !connected
        }
        if let held = heldKey {
            statusLine.title = "Holding \(held.title)"
        } else {
            statusLine.title = connected ? "Listening" + (side.isEmpty ? "" : " · \(side)") : "Waiting for AirPods"
        }

        let checks: [(String, String)] = [
            ("Key", holdKey.id),
            ("Sensitivity", String(threshold)),
        ]
        for (title, selected) in checks {
            for option in statusItem?.menu?.item(withTitle: title)?.submenu?.items ?? [] {
                option.state = (option.representedObject as? String) == selected ? .on : .off
            }
        }
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }
}
