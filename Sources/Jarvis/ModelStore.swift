import CryptoKit
import Foundation
import Observation

struct ModelFile: Sendable {
    let url: URL
    let name: String
    let sha256: String
    let bytes: Int64

    // The same models as Korev.
    static let speech = ModelFile(
        url: URL(string: "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo-q5_0.bin")!,
        name: "ggml-large-v3-turbo-q5_0.bin",
        sha256: "394221709cd5ad1f40c46e6031ca61bce88931e6e088c188294c6d5a55ffa7e2",
        bytes: 574_041_195
    )
    static let voiceActivity = ModelFile(
        url: URL(string: "https://huggingface.co/ggml-org/whisper-vad/resolve/main/ggml-silero-v6.2.0.bin")!,
        name: "ggml-silero-v6.2.0.bin",
        sha256: "2aa269b785eeb53a82983a20501ddf7c1d9c48e33ab63a41391ac6c9f7fb6987",
        bytes: 885_098
    )
}

/// Downloads the voice models once and checks them before they are used.
@MainActor @Observable
final class ModelStore {
    enum Status: Equatable {
        case missing, downloading(Double), ready, failed(String)
    }

    enum Failure: LocalizedError {
        case server(Int), corrupt
        var errorDescription: String? {
            switch self {
            case .server(let code): "The download failed (HTTP \(code)). Try again."
            case .corrupt: "The downloaded voice model is corrupt. Try again."
            }
        }
    }

    private(set) var status: Status
    private let directory: URL
    private let files: [ModelFile]

    init(directory: URL, files: [ModelFile] = [.voiceActivity, .speech]) {
        self.directory = directory
        self.files = files
        let present = files.allSatisfy { FileManager.default.fileExists(atPath: directory.appending(path: $0.name).path) }
        status = present ? .ready : .missing
    }

    /// Notices a model that was deleted outside the app.
    func refresh() {
        guard status == .ready else { return }
        if !files.allSatisfy({ FileManager.default.fileExists(atPath: location(of: $0).path) }) { status = .missing }
    }

    var size: String { files.reduce(0) { $0 + $1.bytes }.formatted(.byteCount(style: .file)) }

    func location(of file: ModelFile) -> URL { directory.appending(path: file.name) }

    func download() async {
        if case .downloading = status { return }
        if status == .ready { return }
        status = .downloading(0)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let total = files.reduce(0) { $0 + $1.bytes }
            var finished: Int64 = 0
            for file in files {
                let before = finished
                try await fetch(file) { [weak self] received in
                    self?.status = .downloading(Double(before + received) / Double(total))
                }
                finished += file.bytes
            }
            status = .ready
        } catch {
            status = .failed(error.localizedDescription)
        }
    }

    private func fetch(_ file: ModelFile, onProgress: @escaping @MainActor (Int64) -> Void) async throws {
        let target = location(of: file)
        guard !FileManager.default.fileExists(atPath: target.path) else { return }
        let progress = DownloadProgress(onProgress)
        let (temporary, response) = try await URLSession.shared.download(from: file.url, delegate: progress)
        defer { try? FileManager.default.removeItem(at: temporary) }
        let code = (response as? HTTPURLResponse)?.statusCode ?? 200
        guard code == 200 else { throw Failure.server(code) }
        guard try await Self.sha256(of: temporary) == file.sha256 else { throw Failure.corrupt }
        try FileManager.default.moveItem(at: temporary, to: target)
    }

    private nonisolated static func sha256(of url: URL) async throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hash = SHA256()
        while let chunk = try handle.read(upToCount: 4 << 20), !chunk.isEmpty { hash.update(data: chunk) }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

/// `URLSession.download(from:delegate:)` reports progress only through the task itself.
private final class DownloadProgress: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    private let onProgress: @MainActor (Int64) -> Void
    private var observation: NSKeyValueObservation?

    init(_ onProgress: @escaping @MainActor (Int64) -> Void) { self.onProgress = onProgress }

    func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {
        observation = task.observe(\.countOfBytesReceived) { [onProgress] task, _ in
            let received = task.countOfBytesReceived
            Task { @MainActor in onProgress(received) }
        }
    }
}
