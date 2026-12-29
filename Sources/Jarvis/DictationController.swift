import AppKit
import Observation

enum DictationPhase { case idle, recording, transcribing }

enum Notice: Equatable {
    case nothingHeard, silentMicrophone, failed, copiedOnly, microphone(String)

    var icon: String {
        switch self {
        case .nothingHeard, .silentMicrophone: "mic.slash"
        case .failed, .microphone: "exclamationmark.triangle"
        case .copiedOnly: "lock"
        }
    }

    var message: String {
        switch self {
        case .nothingHeard: "I didn’t hear anything"
        case .silentMicrophone: "Your microphone is silent. Check it in Sound settings."
        case .failed: "Couldn’t transcribe. The recording is in Jarvis."
        case .copiedOnly: "This field blocks pasting. Your text is copied."
        case .microphone(let reason): reason
        }
    }
}

/// One dictation from the key press to the pasted text.
@MainActor @Observable
final class DictationController {
    static let barCount = 48
    static let savedBarCount = 56
    private static let sampleInterval: Duration = .milliseconds(50)
    private static let noticeDuration: Duration = .seconds(3)

    private(set) var phase = DictationPhase.idle
    private(set) var levels = [Float](repeating: 0, count: barCount)
    private(set) var elapsed: TimeInterval = 0
    private(set) var notice: Notice?
    var isShowing: Bool { phase != .idle || notice != nil }
    /// The dictation being transcribed again from the history window.
    private(set) var retrying: UUID?

    private let preferences: Preferences
    private let history: History
    private let transcriber: Transcriber
    private let recorder = Recorder()
    private var current: (id: UUID, app: String, bundleID: String?, startedAt: Date)?
    private var recordedLevels: [Float] = []
    private var metering: Task<Void, Never>?
    private var transcription: Task<Void, Never>?
    private var noticeTimer: Task<Void, Never>?

    init(preferences: Preferences, history: History, transcriber: Transcriber) {
        self.preferences = preferences
        self.history = history
        self.transcriber = transcriber
    }

    func perform(_ command: HotkeyGesture.Command) {
        switch command {
        case .start: start()
        case .finish: finish()
        case .cancel: cancel()
        }
    }

    private func start() {
        guard phase == .idle else { return }
        let id = UUID()
        let app = NSWorkspace.shared.frontmostApplication
        do {
            try recorder.start(writingTo: history.recording(of: id))
        } catch {
            show(.microphone(error.localizedDescription))
            return
        }
        notice = nil
        current = (id, app?.localizedName ?? "Unknown app", app?.bundleIdentifier, .now)
        levels = Array(repeating: 0, count: Self.barCount)
        recordedLevels = []
        elapsed = 0
        phase = .recording
        play("Tink")
        Task { try? await transcriber.prepare() }
        metering = Task { [weak self] in
            while !Task.isCancelled {
                self?.sampleLevel()
                try? await Task.sleep(for: Self.sampleInterval)
            }
        }
    }

    private func sampleLevel() {
        let level = recorder.level()
        levels.removeFirst()
        levels.append(level)
        recordedLevels.append(level)
        elapsed = recorder.elapsed
    }

    private func stopRecording() {
        elapsed = recorder.elapsed
        metering?.cancel()
        recorder.stop()
    }

    private func finish() {
        guard phase == .recording, let current else { return }
        stopRecording()
        phase = .transcribing
        play("Pop")
        let dictation = Dictation(
            id: current.id, date: current.startedAt, app: current.app, bundleID: current.bundleID,
            duration: elapsed,
            levels: Loudness.summary(recordedLevels, count: Self.savedBarCount), text: nil)
        transcription = Task {
            await deliver(dictation)
            // A cancelled dictation has already reset the state, and a new one may be running.
            if !Task.isCancelled { reset() }
        }
    }

    private func text(of dictation: Dictation) async throws -> String {
        let heard = try await transcriber.transcribe(history.recording(of: dictation.id))
        return Replacement.apply(preferences.replacements, to: heard)
    }

    /// Quiet, because the microphone hears the first one too.
    private func play(_ name: String) {
        guard preferences.sounds, let sound = NSSound(named: name) else { return }
        sound.volume = 0.3
        sound.play()
    }

    private func deliver(_ dictation: Dictation) async {
        do {
            try Task.checkCancellation()
            // Saved before transcribing, so the recording survives whatever goes wrong next.
            try history.add(dictation)
            let text = try await text(of: dictation)
            try Task.checkCancellation()
            if text.isEmpty {
                try history.delete(dictation.id)
                let loudest = dictation.levels.max() ?? 0
                show(loudest < Loudness.silentMicrophone ? .silentMicrophone : .nothingHeard)
                return
            }
            // Paste first: a full disk must not cost you the text.
            if Paster.paste(text) == .copiedOnly { show(.copiedOnly) }
            try history.setText(text, of: dictation.id)
        } catch {
            if !Task.isCancelled { show(.failed) }
        }
    }

    private func cancel() {
        guard phase != .idle, let current else { return }
        if phase == .recording { stopRecording() }
        transcription?.cancel()
        try? history.delete(current.id)
        reset()
    }

    private func reset() {
        current = nil
        transcription = nil
        phase = .idle
    }

    /// Called before the app quits.
    func shutDown() async {
        cancel()
        await transcriber.release()
    }

    /// Transcribes a saved recording whose first attempt failed.
    func retry(_ dictation: Dictation) async {
        guard retrying == nil else { return }
        retrying = dictation.id
        defer { retrying = nil }
        do {
            let text = try await text(of: dictation)
            guard !text.isEmpty else { return show(.nothingHeard) }
            try history.setText(text, of: dictation.id)
        } catch {
            show(.failed)
        }
    }

    private func show(_ notice: Notice) {
        self.notice = notice
        noticeTimer?.cancel()
        noticeTimer = Task {
            try? await Task.sleep(for: Self.noticeDuration)
            if !Task.isCancelled { self.notice = nil }
        }
    }
}
