import AVFoundation
import Observation

/// Plays one saved recording at a time.
@MainActor @Observable
final class Player: NSObject, AVAudioPlayerDelegate {
    private(set) var playing: UUID?
    @ObservationIgnored private var player: AVAudioPlayer?

    var progress: Double {
        guard let player, player.duration > 0 else { return 0 }
        return player.currentTime / player.duration
    }

    func toggle(_ id: UUID, at url: URL) {
        let wasPlaying = playing == id
        stop()
        guard !wasPlaying, let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.delegate = self
        guard player.play() else { return }
        self.player = player
        playing = id
    }

    func stop() {
        player?.stop()
        player = nil
        playing = nil
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let finished = ObjectIdentifier(player)
        Task { @MainActor in
            if let player = self.player, ObjectIdentifier(player) == finished { stop() }
        }
    }
}
