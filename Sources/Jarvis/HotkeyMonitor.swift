import AppKit

/// Watches the keyboard in every app. Needs the Accessibility permission.
@MainActor
final class HotkeyMonitor {
    private static let escape: Int64 = 53

    private let preferences: Preferences
    private let phase: () -> DictationPhase
    private let onCommand: (HotkeyGesture.Command) -> Void
    private var gesture = HotkeyGesture()
    private var tap: CFMachPort?

    init(
        preferences: Preferences, phase: @escaping () -> DictationPhase,
        onCommand: @escaping (HotkeyGesture.Command) -> Void
    ) {
        self.preferences = preferences
        self.phase = phase
        self.onCommand = onCommand
    }

    /// Also replaces a tap that macOS shut off when the permission was taken away.
    func start() {
        if let tap { CFMachPortInvalidate(tap) }
        let mask = CGEventMask(1 << CGEventType.flagsChanged.rawValue | 1 << CGEventType.keyDown.rawValue)
        tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
            callback: { _, type, event, context in
                guard let context else { return Unmanaged.passUnretained(event) }
                let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(context).takeUnretainedValue()
                let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
                let flags = event.flags.rawValue
                // The tap's source is on the main run loop, so this always runs on the main thread.
                let swallow = MainActor.assumeIsolated { monitor.handle(type, keyCode: keyCode, flags: flags) }
                return swallow ? nil : Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        guard let tap else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    /// Returns true when the event must not reach the focused app.
    private func handle(_ type: CGEventType, keyCode: Int64, flags: UInt64) -> Bool {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
        case .flagsChanged where keyCode == preferences.key.keyCode:
            send(flags & preferences.key.flag != 0 ? .shortcutDown : .shortcutUp)
        case .keyDown where keyCode == Self.escape:
            return send(.escape)
        case .keyDown:
            send(.otherKey)
        default:
            break
        }
        return false
    }

    @discardableResult
    private func send(_ event: HotkeyGesture.Event) -> Bool {
        let now = ProcessInfo.processInfo.systemUptime
        guard let command = gesture.handle(event, at: now, phase: phase(), mode: preferences.mode) else { return false }
        // Starting the microphone takes a moment. A tap that blocks delays every key press.
        DispatchQueue.main.async { [onCommand] in onCommand(command) }
        return true
    }
}
