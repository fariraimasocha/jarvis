import Foundation

/// Turns raw key events into dictation commands. A quick tap keeps recording until the
/// next tap; a longer hold records until the key is released. The mode can rule out either.
struct HotkeyGesture {
    enum Event { case shortcutDown, shortcutUp, otherKey, escape }
    enum Command { case start, finish, cancel }

    static let holdThreshold: TimeInterval = 0.35

    private var pressedAt: TimeInterval?

    mutating func handle(
        _ event: Event, at time: TimeInterval, phase: DictationPhase, mode: ShortcutMode = .tapOrHold
    ) -> Command? {
        switch event {
        case .shortcutDown:
            switch phase {
            case .idle:
                pressedAt = time
                return .start
            case .recording:
                return .finish
            case .transcribing:
                return nil
            }
        case .shortcutUp:
            defer { pressedAt = nil }
            guard phase == .recording, let pressedAt else { return nil }
            let held = time - pressedAt >= Self.holdThreshold
            switch mode {
            case .tapOrHold: return held ? .finish : nil
            case .tap: return nil
            case .hold: return held ? .finish : .cancel
            }
        case .otherKey:
            // The shortcut plus a key is a shortcut or a special character, not a dictation.
            guard pressedAt != nil, phase == .recording else { return nil }
            pressedAt = nil
            return .cancel
        case .escape:
            pressedAt = nil
            return phase == .idle ? nil : .cancel
        }
    }
}
