import Foundation

/// The last seven days, today included.
// ponytail: counted from the history, so deleting a dictation lowers the numbers. Keep totals apart if that matters.
struct WeekStats {
    static let typingSpeed = 40.0

    /// Oldest first; today is last.
    let days: [(day: Date, words: Int)]
    let words: Int
    /// Nil until something has been said.
    let wordsPerMinute: Int?
    let minutesSaved: Int
    /// Most words first.
    let apps: [(name: String, bundleID: String?, words: Int)]

    init(_ dictations: [Dictation], now: Date = .now, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        let week = (0..<7).reversed().map { calendar.date(byAdding: .day, value: -$0, to: today)! }
        var counts: [Date: Int] = [:]
        var minutes = 0.0
        var apps: [String: (name: String, bundleID: String?, words: Int)] = [:]
        for dictation in dictations {
            let day = calendar.startOfDay(for: dictation.date)
            guard week.contains(day), let text = dictation.text else { continue }
            let words = text.wordCount
            counts[day, default: 0] += words
            apps[dictation.app, default: (dictation.app, dictation.bundleID, 0)].words += words
            minutes += dictation.duration / 60
        }
        days = week.map { ($0, counts[$0] ?? 0) }
        words = counts.values.reduce(0, +)
        wordsPerMinute = words > 0 && minutes > 0 ? Int((Double(words) / minutes).rounded()) : nil
        self.apps = apps.values.sorted { ($1.words, $0.name) < ($0.words, $1.name) }
        minutesSaved = max(0, Int(Double(words) / Self.typingSpeed - minutes))
    }
}

extension String {
    var wordCount: Int { split(whereSeparator: \.isWhitespace).count }
}
