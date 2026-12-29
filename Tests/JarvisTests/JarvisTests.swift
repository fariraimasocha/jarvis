import Foundation
import Testing

@testable import Jarvis

struct HotkeyGestureTests {
    @Test func tapKeepsRecordingUntilTheNextTap() {
        var gesture = HotkeyGesture()
        #expect(gesture.handle(.shortcutDown, at: 0, phase: .idle) == .start)
        #expect(gesture.handle(.shortcutUp, at: 0.1, phase: .recording) == nil)
        #expect(gesture.handle(.shortcutDown, at: 5, phase: .recording) == .finish)
        #expect(gesture.handle(.shortcutUp, at: 5.1, phase: .transcribing) == nil)
    }

    @Test func holdFinishesOnRelease() {
        var gesture = HotkeyGesture()
        #expect(gesture.handle(.shortcutDown, at: 0, phase: .idle) == .start)
        #expect(gesture.handle(.shortcutUp, at: 2, phase: .recording) == .finish)
    }

    @Test func optionWithAnotherKeyIsNotADictation() {
        var gesture = HotkeyGesture()
        _ = gesture.handle(.shortcutDown, at: 0, phase: .idle)
        #expect(gesture.handle(.otherKey, at: 0.1, phase: .recording) == .cancel)
        #expect(gesture.handle(.shortcutUp, at: 2, phase: .idle) == nil)
    }

    @Test func typingDuringATappedDictationKeepsIt() {
        var gesture = HotkeyGesture()
        _ = gesture.handle(.shortcutDown, at: 0, phase: .idle)
        _ = gesture.handle(.shortcutUp, at: 0.1, phase: .recording)
        #expect(gesture.handle(.otherKey, at: 1, phase: .recording) == nil)
    }

    @Test func tapModeIgnoresHowLongTheKeyIsHeld() {
        var gesture = HotkeyGesture()
        #expect(gesture.handle(.shortcutDown, at: 0, phase: .idle, mode: .tap) == .start)
        #expect(gesture.handle(.shortcutUp, at: 3, phase: .recording, mode: .tap) == nil)
        #expect(gesture.handle(.shortcutDown, at: 5, phase: .recording, mode: .tap) == .finish)
    }

    @Test func holdModeDropsAnAccidentalTap() {
        var gesture = HotkeyGesture()
        _ = gesture.handle(.shortcutDown, at: 0, phase: .idle, mode: .hold)
        #expect(gesture.handle(.shortcutUp, at: 0.1, phase: .recording, mode: .hold) == .cancel)
        _ = gesture.handle(.shortcutDown, at: 1, phase: .idle, mode: .hold)
        #expect(gesture.handle(.shortcutUp, at: 3, phase: .recording, mode: .hold) == .finish)
    }

    @Test func escapeCancelsOnlyWhileBusy() {
        var gesture = HotkeyGesture()
        #expect(gesture.handle(.escape, at: 0, phase: .idle) == nil)
        #expect(gesture.handle(.escape, at: 0, phase: .recording) == .cancel)
        #expect(gesture.handle(.escape, at: 0, phase: .transcribing) == .cancel)
    }
}

struct TextTests {
    @Test func dictationsDoNotRunIntoEachOther() {
        #expect(Paster.spaced("Hello.", after: nil) == "Hello.")
        #expect(Paster.spaced("Hello.", after: ".") == " Hello.")
        #expect(Paster.spaced("Hello.", after: "\n") == "Hello.")
        #expect(Paster.spaced("Hello.", after: "(") == "Hello.")
    }

    @Test func dictionaryReplacesWholeWords() throws {
        let words = try [("cloud", "Cloud9"), ("cloud code", "Claude Code"), ("cloud9", "wrong"), ("c++", "C$1\\"), ("tariro", "Tariro")]
            .map { try #require(Replacement(heard: $0.0, written: $0.1)) }
        func fixed(_ text: String) -> String { Replacement.apply(words, to: text) }
        #expect(fixed("Open Cloud  Code, then ask TARIRO.") == "Open Claude Code, then ask Tariro.")
        #expect(fixed("The cloud is cloudy.") == "The Cloud9 is cloudy.")
        #expect(fixed("I like C++!") == "I like C$1\\!")
        #expect(fixed("Nothing here 👋🏾 tariro") == "Nothing here 👋🏾 Tariro")
        #expect(Replacement(heard: "  ", written: "x") == nil)
        #expect(Replacement(heard: "x", written: " ") == nil)
    }

    @Test func weekCountsOnlyTheLastSevenDays() {
        let now = Date.now, calendar = Calendar.current
        func said(_ text: String?, daysAgo: Int, duration: TimeInterval) -> Dictation {
            Dictation(
                id: UUID(), date: calendar.date(byAdding: .day, value: -daysAgo, to: now)!, app: "Notes", bundleID: nil,
                duration: duration, levels: [], text: text)
        }
        let hundred = Array(repeating: "word", count: 100).joined(separator: " ")
        let week = WeekStats(
            [
                said(hundred, daysAgo: 0, duration: 30), said(hundred, daysAgo: 6, duration: 30),
                said(hundred, daysAgo: 7, duration: 30), said(nil, daysAgo: 0, duration: 600),
            ], now: now)
        #expect(week.days.map(\.words) == [100, 0, 0, 0, 0, 0, 100])
        #expect(week.words == 200)
        #expect(week.wordsPerMinute == 200)
        #expect(week.minutesSaved == 4)
        #expect(week.apps.map(\.words) == [200] && week.apps.first?.name == "Notes")
        #expect(WeekStats([]).wordsPerMinute == nil)
        #expect(WeekStats([said("Hi", daysAgo: 0, duration: 60)], now: now).minutesSaved == 0)
    }

    @Test func summaryKeepsPeaks() {
        #expect(Loudness.summary([0, 1, 0, 0.5], count: 2) == [1, 0.5])
        #expect(Loudness.summary([0.3], count: 3) == [0.3, 0.3, 0.3])
        #expect(Loudness.summary([], count: 2) == [0, 0])
        #expect(Loudness.level(decibels: -160) < 0.01)
        #expect(Loudness.level(decibels: 0) == 1)
    }
}

@MainActor
struct StorageTests {
    let directory = FileManager.default.temporaryDirectory.appending(path: "jarvis-\(UUID().uuidString)")

    private func sample() -> Dictation {
        Dictation(id: UUID(), date: .now, app: "Notes", bundleID: nil, duration: 3, levels: [0.5], text: nil)
    }

    @Test func historySurvivesARestart() throws {
        let history = try History(directory: directory)
        let kept = sample(), deleted = sample()
        try history.add(kept)
        try history.add(deleted)
        try Data([1]).write(to: history.recording(of: deleted.id))
        try history.setText("Hello", of: kept.id)
        try history.delete(deleted.id)
        #expect(!FileManager.default.fileExists(atPath: history.recording(of: deleted.id).path))
        #expect(try History(directory: directory).dictations.map(\.text) == ["Hello"])
    }

    @Test func deletingEverythingRemovesTheRecordings() throws {
        let history = try History(directory: directory)
        let dictation = sample()
        try history.add(dictation)
        try Data(count: 10).write(to: history.recording(of: dictation.id))
        #expect(history.size == 10)
        try history.deleteAll()
        #expect(history.size == 0)
        #expect(!FileManager.default.fileExists(atPath: history.recording(of: dictation.id).path))
        #expect(try History(directory: directory).dictations.isEmpty)
    }

    @Test func preferencesSurviveARestart() throws {
        let name = "jarvis-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let preferences = Preferences(defaults: defaults)
        #expect(preferences.key == .rightOption && preferences.mode == .tapOrHold && !preferences.sounds)
        preferences.key = .rightCommand
        preferences.mode = .hold
        preferences.sounds = true
        preferences.add(try #require(Replacement(heard: "super base", written: "Superbase")))
        preferences.add(try #require(Replacement(heard: "Super  Base", written: "Supabase")))
        let restarted = Preferences(defaults: defaults)
        #expect(restarted.key == .rightCommand && restarted.mode == .hold && restarted.sounds)
        #expect(restarted.replacements.map(\.written) == ["Supabase"])
    }

    @Test func unreadableHistoryIsKept() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: directory.appending(path: "history.json"))
        #expect(try History(directory: directory).dictations.isEmpty)
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        #expect(files.contains { $0.hasPrefix("history-unreadable-") })
    }

    @Test func downloadsAndChecksAModel() async {
        let store = ModelStore(directory: directory, files: [.voiceActivity])
        #expect(store.status == .missing)
        await store.download()
        #expect(store.status == .ready)
        #expect(ModelStore(directory: directory, files: [.voiceActivity]).status == .ready)
        try? FileManager.default.removeItem(at: store.location(of: .voiceActivity))
        store.refresh()
        #expect(store.status == .missing)
    }

    @Test func refusesACorruptModel() async {
        let good = ModelFile.voiceActivity
        let bad = ModelFile(url: good.url, name: good.name, sha256: "0", bytes: good.bytes)
        let store = ModelStore(directory: directory, files: [bad])
        await store.download()
        #expect(store.status == .failed(ModelStore.Failure.corrupt.localizedDescription))
        #expect(!FileManager.default.fileExists(atPath: store.location(of: bad).path))
    }
}

private func model(_ file: ModelFile) -> URL {
    URL.applicationSupportDirectory.appending(path: "Jarvis/models/\(file.name)")
}

/// Uses the real model, so these run only once Jarvis has downloaded it.
@Suite(.serialized, .enabled(if: FileManager.default.fileExists(atPath: model(.speech).path)))
struct TranscriberTests {
    private let transcriber = Transcriber(speechModel: model(.speech), voiceActivityModel: model(.voiceActivity))

    private func run(_ tool: String, _ arguments: [String]) throws {
        let process = try Process.run(URL(filePath: tool), arguments: arguments)
        process.waitUntilExit()
        #expect(process.terminationStatus == 0)
    }

    private func speech(_ words: String) throws -> URL {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).wav")
        try run("/usr/bin/say", ["-o", file.path, "--data-format=LEI16@16000", words])
        return file
    }

    @Test func transcribesSpeech() async throws {
        let file = try speech("Please send the report to the office before Friday. Is the bus still running?")
        try await transcriber.prepare()
        _ = try await transcriber.transcribe(file)
        let started = ContinuousClock.now
        let text = try await transcriber.transcribe(file)
        print("TRANSCRIBED in \(ContinuousClock.now - started): \(text)")
        #expect(text.localizedCaseInsensitiveContains("send the report to the office before Friday"))
        #expect(text.hasSuffix("?"))
    }

    @Test func transcribesAShortWord() async throws {
        #expect(try await transcriber.transcribe(speech("Hello")).localizedCaseInsensitiveContains("hello"))
    }

    @Test func silenceGivesNothing() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).wav")
        var wav = Data("RIFF".utf8)
        func number<T: FixedWidthInteger>(_ value: T) { withUnsafeBytes(of: value.littleEndian) { wav.append(contentsOf: $0) } }
        let bytes = 64_000
        number(UInt32(36 + bytes)); wav.append(Data("WAVEfmt ".utf8)); number(UInt32(16)); number(UInt16(1))
        number(UInt16(1)); number(UInt32(16_000)); number(UInt32(32_000)); number(UInt16(2)); number(UInt16(16))
        wav.append(Data("data".utf8)); number(UInt32(bytes)); wav.append(Data(count: bytes))
        try wav.write(to: file)
        #expect(try await transcriber.transcribe(file).isEmpty)
    }

    @Test func cancellingStopsTheWork() async throws {
        let file = try speech(String(repeating: "This is a long sentence that takes a while to read. ", count: 20))
        try await transcriber.prepare()
        let work = Task { try await transcriber.transcribe(file) }
        try await Task.sleep(for: .milliseconds(300))
        let started = ContinuousClock.now
        work.cancel()
        await #expect(throws: CancellationError.self) { try await work.value }
        #expect(ContinuousClock.now - started < .seconds(3))
    }
}
