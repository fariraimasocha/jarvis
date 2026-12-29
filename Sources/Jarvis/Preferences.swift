import Foundation
import Observation

enum ShortcutKey: String, CaseIterable, Identifiable {
    case rightOption, leftOption, rightCommand

    var id: Self { self }

    var name: String {
        switch self {
        case .rightOption: "Right Option"
        case .leftOption: "Left Option"
        case .rightCommand: "Right Command"
        }
    }

    var symbol: String {
        switch self {
        case .rightOption: "right ⌥"
        case .leftOption: "left ⌥"
        case .rightCommand: "right ⌘"
        }
    }

    var keyCode: Int64 {
        switch self {
        case .rightOption: 61
        case .leftOption: 58
        case .rightCommand: 54
        }
    }

    /// The NX_DEVICE… masks, which tell a right key from a left one.
    var flag: UInt64 {
        switch self {
        case .rightOption: 0x40
        case .leftOption: 0x20
        case .rightCommand: 0x10
        }
    }
}

enum ShortcutMode: String, CaseIterable, Identifiable {
    case tapOrHold, tap, hold

    var id: Self { self }

    var name: String {
        switch self {
        case .tapOrHold: "Tap or hold"
        case .tap: "Tap"
        case .hold: "Hold"
        }
    }

    var detail: String {
        switch self {
        case .tapOrHold: "Tap to start and tap to stop, or hold while you talk"
        case .tap: "Tap to start, tap again to stop"
        case .hold: "Records only while you hold the key"
        }
    }
}

/// What the user chose, kept in UserDefaults.
@MainActor @Observable
final class Preferences {
    var key: ShortcutKey { didSet { defaults.set(key.rawValue, forKey: "shortcutKey") } }
    var mode: ShortcutMode { didSet { defaults.set(mode.rawValue, forKey: "shortcutMode") } }
    var sounds: Bool { didSet { defaults.set(sounds, forKey: "sounds") } }
    private(set) var replacements: [Replacement] {
        didSet { defaults.set(try? JSONEncoder().encode(replacements), forKey: "replacements") }
    }
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        key = defaults.string(forKey: "shortcutKey").flatMap(ShortcutKey.init) ?? .rightOption
        mode = defaults.string(forKey: "shortcutMode").flatMap(ShortcutMode.init) ?? .tapOrHold
        sounds = defaults.bool(forKey: "sounds")
        replacements = defaults.data(forKey: "replacements")
            .flatMap { try? JSONDecoder().decode([Replacement].self, from: $0) } ?? []
    }

    /// A second entry for the same words replaces the first.
    func add(_ replacement: Replacement) {
        replacements = [replacement] + replacements.filter { $0.id != replacement.id }
    }

    func remove(_ replacement: Replacement) {
        replacements.removeAll { $0.id == replacement.id }
    }
}
