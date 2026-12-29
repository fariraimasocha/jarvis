import AVFoundation

/// Records the default microphone straight to a file, which is also what the history plays back.
@MainActor
final class Recorder {
    enum Failure: LocalizedError {
        case couldNotStart
        var errorDescription: String? { "The microphone could not start. Check your input device." }
    }

    /// 16 kHz mono is what Whisper reads, so nothing has to be converted afterwards.
    private static let format: [String: Any] = [
        AVFormatIDKey: kAudioFormatLinearPCM,
        AVSampleRateKey: Transcriber.sampleRate,
        AVNumberOfChannelsKey: 1,
        AVLinearPCMBitDepthKey: 16,
        AVLinearPCMIsFloatKey: false,
    ]

    private var recorder: AVAudioRecorder?
    private let mute = MicrophoneMute()

    func start(writingTo url: URL) throws {
        let recorder = try AVAudioRecorder(url: url, settings: Self.format)
        recorder.isMeteringEnabled = true
        mute.suspend()
        guard recorder.record() else {
            mute.resume()
            throw Failure.couldNotStart
        }
        self.recorder = recorder
    }

    func level() -> Float {
        guard let recorder else { return 0 }
        recorder.updateMeters()
        return Loudness.level(decibels: recorder.averagePower(forChannel: 0))
    }

    var elapsed: TimeInterval { recorder?.currentTime ?? 0 }

    func stop() {
        recorder?.stop()
        recorder = nil
        mute.resume()
    }
}
