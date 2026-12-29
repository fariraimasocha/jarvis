import AVFoundation
import os
import whisper

/// Runs Whisper on the GPU. The model stays in memory between dictations and is released when idle.
actor Transcriber {
    enum Failure: LocalizedError {
        case modelDidNotLoad, transcriptionFailed
        var errorDescription: String? {
            switch self {
            case .modelDidNotLoad: "The voice model could not be loaded."
            case .transcriptionFailed: "The recording could not be transcribed."
            }
        }
    }

    static let sampleRate = 16_000.0
    private static let idleRelease: Duration = .seconds(600)
    /// Whisper rejects clips shorter than a second, so short ones are padded with silence.
    private static let minimumSamples = Int(sampleRate * 1.1)

    private let speechModel: URL
    private let voiceActivityModel: URL
    private var model: LoadedModel?
    private var idleTimer: Task<Void, Never>?

    init(speechModel: URL, voiceActivityModel: URL) {
        self.speechModel = speechModel
        self.voiceActivityModel = voiceActivityModel
    }

    /// Loads the model. Called when recording starts, so it is ready by the time you stop talking.
    func prepare() throws {
        releaseWhenIdle()
        if model == nil { model = try LoadedModel(speech: speechModel, voiceActivity: voiceActivityModel) }
    }

    /// Returns an empty string when nobody spoke. Whisper invents words for silence, so that is checked first.
    func transcribe(_ recording: URL) async throws -> String {
        let cancelled = CancelFlag()
        return try await withTaskCancellationHandler {
            try transcribe(recording, cancelled: cancelled)
        } onCancel: {
            cancelled.set()
        }
    }

    private func transcribe(_ recording: URL, cancelled: CancelFlag) throws -> String {
        try Task.checkCancellation()
        try prepare()
        guard let model else { throw Failure.modelDidNotLoad }
        var samples = try Self.samples(of: recording)
        guard model.hasSpeech(samples) else { return "" }
        if samples.count < Self.minimumSamples {
            samples += Array(repeating: 0, count: Self.minimumSamples - samples.count)
        }

        var params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY)
        params.temperature = 0
        params.no_context = true
        params.no_timestamps = false
        params.print_progress = false
        params.print_realtime = false
        params.print_timestamps = false
        params.n_threads = Int32(max(1, min(8, ProcessInfo.processInfo.activeProcessorCount - 2)))
        // Whisper asks between steps, so cancelling stops the work early.
        params.abort_callback = { flag in
            flag.map { Unmanaged<CancelFlag>.fromOpaque($0).takeUnretainedValue().isSet } ?? false
        }
        params.abort_callback_user_data = Unmanaged.passUnretained(cancelled).toOpaque()

        let status = "en".withCString { language in
            params.language = language
            return whisper_full(model.whisper, params, samples, Int32(samples.count))
        }
        try Task.checkCancellation()
        guard status == 0 else { throw Failure.transcriptionFailed }
        return (0..<whisper_full_n_segments(model.whisper))
            .map { String(cString: whisper_full_get_segment_text(model.whisper, $0)) }
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Must finish before the app exits: Whisper's GPU code aborts the process if a model is still loaded.
    func release() { model = nil }

    private func releaseWhenIdle() {
        idleTimer?.cancel()
        idleTimer = Task { [weak self] in
            try? await Task.sleep(for: Self.idleRelease)
            guard !Task.isCancelled else { return }
            await self?.release()
        }
    }

    private static func samples(of url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
        guard file.length > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))
        else { return [] }
        try file.read(into: buffer)
        guard let channel = buffer.floatChannelData?[0] else { return [] }
        return Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
    }
}

private final class CancelFlag: Sendable {
    private let flag = OSAllocatedUnfairLock(initialState: false)
    var isSet: Bool { flag.withLock { $0 } }
    func set() { flag.withLock { $0 = true } }
}

/// Owns the memory of both models.
private final class LoadedModel {
    let whisper: OpaquePointer
    private let voiceActivity: OpaquePointer

    init(speech: URL, voiceActivity: URL) throws {
        whisper_log_set({ _, _, _ in }, nil)
        var speechParams = whisper_context_default_params()
        speechParams.use_gpu = true
        speechParams.flash_attn = true
        guard let whisper = whisper_init_from_file_with_params(speech.path, speechParams) else {
            throw Transcriber.Failure.modelDidNotLoad
        }
        var activityParams = whisper_vad_default_context_params()
        activityParams.use_gpu = false
        guard let detector = whisper_vad_init_from_file_with_params(voiceActivity.path, activityParams) else {
            whisper_free(whisper)
            throw Transcriber.Failure.modelDidNotLoad
        }
        self.whisper = whisper
        self.voiceActivity = detector
    }

    deinit {
        whisper_free(whisper)
        whisper_vad_free(voiceActivity)
    }

    func hasSpeech(_ samples: [Float]) -> Bool {
        guard let segments = whisper_vad_segments_from_samples(
            voiceActivity, whisper_vad_default_params(), samples, Int32(samples.count))
        else { return false }
        defer { whisper_vad_free_segments(segments) }
        return whisper_vad_segments_n_segments(segments) > 0
    }
}
