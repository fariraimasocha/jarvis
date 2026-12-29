import Foundation

/// The waveform's bar heights, 0...1. Same curve as Korev's recording bar.
enum Loudness {
    private static let gain: Float = 1.8
    /// Below the noise of any real room (about −83 dB): the microphone is delivering nothing at all.
    static let silentMicrophone: Float = 0.015

    static func level(decibels: Float) -> Float {
        let rms = pow(10, decibels / 20)
        return min(1, rms.squareRoot() * gain)
    }

    /// Shrinks a whole recording to `count` bars, keeping the loudest moment of each.
    static func summary(_ levels: [Float], count: Int) -> [Float] {
        guard !levels.isEmpty else { return Array(repeating: 0, count: count) }
        return (0..<count).map { bar in
            let start = bar * levels.count / count
            let end = max(start + 1, (bar + 1) * levels.count / count)
            return levels[start..<end].max() ?? 0
        }
    }
}
