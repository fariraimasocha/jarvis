import Foundation
import Observation

struct Dictation: Codable, Identifiable, Equatable {
    let id: UUID
    let date: Date
    let app: String
    let bundleID: String?
    let duration: TimeInterval
    let levels: [Float]
    /// Nil until the recording has been transcribed.
    var text: String?
}

/// Past dictations: one JSON file, and one recording each beside it.
// ponytail: every change rewrites the whole file. Move to SQLite at tens of thousands of dictations.
@MainActor @Observable
final class History {
    private(set) var dictations: [Dictation] = []
    private let directory: URL
    private var file: URL { directory.appending(path: "history.json") }

    init(directory: URL) throws {
        self.directory = directory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        guard let data = try? Data(contentsOf: file) else { return }
        do {
            dictations = try JSONDecoder().decode([Dictation].self, from: data)
        } catch {
            // Keep a file we cannot read instead of overwriting it with an empty history.
            let aside = directory.appending(path: "history-unreadable-\(Int(Date.now.timeIntervalSince1970)).json")
            try FileManager.default.moveItem(at: file, to: aside)
        }
    }

    func recording(of id: UUID) -> URL { directory.appending(path: "\(id.uuidString).wav") }

    /// Newest first.
    func add(_ dictation: Dictation) throws {
        dictations.insert(dictation, at: 0)
        try save()
    }

    func setText(_ text: String, of id: UUID) throws {
        guard let index = dictations.firstIndex(where: { $0.id == id }) else { return }
        dictations[index].text = text
        try save()
    }

    func delete(_ id: UUID) throws {
        dictations.removeAll { $0.id == id }
        try save()
        try? FileManager.default.removeItem(at: recording(of: id))
    }

    func deleteAll() throws {
        let deleted = dictations
        dictations = []
        try save()
        for dictation in deleted { try? FileManager.default.removeItem(at: recording(of: dictation.id)) }
    }

    /// Bytes used by the recordings.
    var size: Int {
        dictations.reduce(0) { total, dictation in
            total + ((try? recording(of: dictation.id).resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        }
    }

    private func save() throws {
        try JSONEncoder().encode(dictations).write(to: file, options: .atomic)
    }
}
