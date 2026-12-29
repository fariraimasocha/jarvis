import SwiftUI

struct HomeView: View {
    private static let appCount = 4

    let history: History
    let preferences: Preferences
    /// Nil opens the history at the top.
    let onOpen: (Dictation?) -> Void

    var body: some View {
        let week = WeekStats(history.dictations)
        PageLayout(page: .home) {
        } content: { size in
            HStack(spacing: size.isWide ? 24 : 12) {
                StatCard(title: "Words this week", value: week.words.formatted(), isLarge: size.isWide)
                StatCard(title: "Speaking speed", value: week.wordsPerMinute?.formatted() ?? "–", unit: "wpm", isLarge: size.isWide)
                StatCard(title: "Saved over typing", value: week.minutesSaved.formatted(), unit: "min", isLarge: size.isWide)
                    .help("Compared with typing \(Int(WeekStats.typingSpeed)) words a minute")
            }
            if size.isWide {
                HStack(alignment: .top, spacing: 24) {
                    VStack(spacing: 24) {
                        // The chart takes the height that is left, within reason.
                        chart(week, height: min(170, max(110, size.height - 660)))
                        apps(week)
                    }
                    latest(6, fills: true).frame(width: min(480, size.width * 0.38))
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                chart(week, height: 88)
                latest(3)
                if !week.apps.isEmpty { apps(week) }
            }
        }
    }

    private func chart(_ week: WeekStats, height: CGFloat) -> some View {
        CardSection(title: "Words per day") { WeekChart(days: week.days, height: height) }
    }

    private func apps(_ week: WeekStats) -> some View {
        CardSection(title: "Where you dictate") {
            if week.apps.isEmpty {
                Text("The apps you talk into show up here.")
                    .font(Theme.font(13)).foregroundStyle(Theme.soft).padding(24)
            }
            ForEach(week.apps.prefix(Self.appCount), id: \.name) { app in
                if app.name != week.apps.first?.name { Hairline() }
                HStack(spacing: 14) {
                    Image(nsImage: AppIcon.of(app.bundleID)).resizable().frame(width: 24, height: 24)
                        .accessibilityHidden(true)
                    Text(app.name).font(Theme.font(14)).foregroundStyle(Theme.ink).lineLimit(1)
                    Spacer()
                    Text("\(app.words.formatted()) \(app.words == 1 ? "word" : "words")")
                        .font(Theme.font(13)).foregroundStyle(Theme.soft)
                }
                .padding(.horizontal, 18)
                .frame(height: 48)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func latest(_ count: Int, fills: Bool = false) -> some View {
        CardSection(title: "Latest", fills: fills) {
            if history.dictations.isEmpty {
                VStack(spacing: 6) {
                    Text("Nothing here yet").font(Theme.font(15, .medium)).foregroundStyle(Theme.ink)
                    Text("Click into any text field, \(preferences.mode.name.lowercased()) \(preferences.key.symbol) and start talking. Esc cancels.")
                        .font(Theme.font(13)).lineSpacing(3).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: fills ? .infinity : nil)
            }
            ForEach(history.dictations.prefix(count)) { dictation in
                if dictation.id != history.dictations.first?.id { Hairline() }
                DictationRow(dictation: dictation, onSelect: { onOpen(dictation) }) {}
            }
            // Closes the last row when the card is taller than the list.
            if fills, !history.dictations.isEmpty { Hairline() }
        }
        .overlay(alignment: .topTrailing) {
            if !history.dictations.isEmpty {
                Button("See all") { onOpen(nil) }
                    .buttonStyle(.plain).font(Theme.font(13, .medium)).foregroundStyle(Theme.accent)
            }
        }
    }
}

private struct StatCard: View {
    let title: String
    let value: String
    var unit: String?
    let isLarge: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(Theme.font(13)).foregroundStyle(Theme.soft).lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(value).font(Theme.font(isLarge ? 36 : 28, .semibold)).tracking(-0.8).foregroundStyle(Theme.ink)
                if let unit { Text(unit).font(Theme.font(isLarge ? 15 : 13)).foregroundStyle(Theme.soft) }
            }
        }
        .padding(EdgeInsets(top: 16, leading: 18, bottom: 14, trailing: 12))
        .frame(maxWidth: .infinity, alignment: .leading)
        .groupedCard()
        .accessibilityElement(children: .combine)
    }
}

/// Words per day. Each day has a full-height track, so a quiet week still reads as a chart.
private struct WeekChart: View {
    /// A few words must not fill the chart.
    private static let smallestScale = 100

    let days: [(day: Date, words: Int)]
    let height: CGFloat

    var body: some View {
        let top = max(Self.smallestScale, days.map(\.words).max() ?? 0)
        HStack(spacing: 12) {
            ForEach(days, id: \.day) { day, words in
                let isToday = day == days.last?.day
                VStack(spacing: 10) {
                    Text(words > 0 ? words.formatted() : " ")
                        .foregroundStyle(isToday ? Theme.ink : Theme.secondary)
                    RoundedRectangle(cornerRadius: 8).fill(Theme.track)
                        .overlay(alignment: .bottom) {
                            if words > 0 {
                                Rectangle().fill(isToday ? Theme.accent : Theme.chartBar)
                                    .frame(height: max(6, CGFloat(words) / CGFloat(top) * height))
                            }
                        }
                        .clipShape(.rect(cornerRadius: 8))
                        .frame(height: height)
                    Text(isToday ? "Today" : day.formatted(.dateTime.weekday(.abbreviated)))
                        .foregroundStyle(isToday ? Theme.ink : Theme.soft)
                }
                .font(Theme.font(12, isToday ? .medium : .regular))
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(isToday ? "Today" : day.formatted(.dateTime.weekday(.wide))), \(words) words")
            }
        }
        .padding(EdgeInsets(top: 16, leading: 18, bottom: 16, trailing: 18))
    }
}
