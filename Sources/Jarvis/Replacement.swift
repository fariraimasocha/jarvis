import Foundation

/// Words the voice model gets wrong, and what to write instead.
struct Replacement: Codable, Identifiable, Equatable {
    let heard: String
    let written: String

    var id: String { heard.lowercased() }

    /// Nil when either side is blank.
    init?(heard: String, written: String) {
        self.heard = heard.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        self.written = written.trimmingCharacters(in: .whitespacesAndNewlines)
        if self.heard.isEmpty || self.written.isEmpty { return nil }
    }

    /// Replaces whole words in one pass, so one entry never changes what another one wrote.
    static func apply(_ replacements: [Replacement], to text: String) -> String {
        guard !replacements.isEmpty else { return text }
        // Longest first, so "cloud code" wins over "cloud".
        let ordered = replacements.sorted { $0.heard.count > $1.heard.count }
        let choices = ordered.map { replacement in
            let words = replacement.heard.split(separator: " ").map { NSRegularExpression.escapedPattern(for: String($0)) }
            return "(\(words.joined(separator: "\\s+")))"
        }
        let pattern = "(?<![\\p{L}\\p{N}])(?:\(choices.joined(separator: "|")))(?![\\p{L}\\p{N}])"
        guard let expression = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return text }
        let result = NSMutableString(string: text)
        let matches = expression.matches(in: text, range: NSRange(location: 0, length: result.length))
        for match in matches.reversed() {
            guard let index = ordered.indices.first(where: { match.range(at: $0 + 1).location != NSNotFound }) else { continue }
            result.replaceCharacters(in: match.range, with: ordered[index].written)
        }
        return result as String
    }
}
