import SwiftUI

struct HistoryView: View {
    let history: History
    let controller: DictationController
    @Binding var selected: UUID?

    @State private var player = Player()
    @State private var search = ""
    @FocusState private var isSearching: Bool

    private var days: [(day: Date, dictations: [Dictation])] {
        let found = search.isEmpty
            ? history.dictations
            : history.dictations.filter {
                $0.text?.localizedStandardContains(search) == true || $0.app.localizedStandardContains(search)
            }
        return Dictionary(grouping: found) { Calendar.current.startOfDay(for: $0.date) }
            .map { (day: $0.key, dictations: $0.value) }
            .sorted { $0.day > $1.day }
    }

    var body: some View {
        PageLayout(page: .history, fillsWhenWide: true) {
            if !history.dictations.isEmpty { searchField }
        } content: { size in
            let days = days
            let shown = days.flatMap(\.dictations)
            if history.dictations.isEmpty {
                EmptyMessage(title: "Nothing here yet", detail: "What you dictate is kept here, with the recording.", fills: size.isWide)
            } else if let open = shown.first(where: { $0.id == selected }) ?? shown.first {
                if size.isWide {
                    HStack(alignment: .top, spacing: 24) {
                        ScrollView { list(days, open: open, showsControls: false) }
                            .frame(width: min(440, size.width * 0.36))
                        DictationDetail(dictation: open, controls: controls(for: open, fillsWidth: true))
                    }
                } else {
                    list(days, open: open, showsControls: true)
                }
            } else {
                EmptyMessage(title: "No results for “\(search)”", detail: "Try fewer words, or the name of an app.", fills: size.isWide)
            }
        }
    }

    private func list(_ days: [(day: Date, dictations: [Dictation])], open: Dictation, showsControls: Bool) -> some View {
        LazyVStack(spacing: 24) {
            ForEach(days, id: \.day) { day in
                CardSection(title: Self.name(of: day.day)) {
                    ForEach(day.dictations) { dictation in
                        if dictation.id != day.dictations.first?.id { Hairline() }
                        let isOpen = dictation.id == open.id
                        DictationRow(
                            dictation: dictation, isSelected: isOpen, showsControls: isOpen && showsControls,
                            onSelect: { selected = dictation.id }
                        ) {
                            controls(for: dictation)
                        }
                    }
                }
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").font(.system(size: 12)).foregroundStyle(Theme.soft)
                .accessibilityHidden(true)
            TextField("Search", text: $search, prompt: Text("Search").foregroundStyle(Theme.soft))
                .textFieldStyle(.plain).font(Theme.font(13)).foregroundStyle(Theme.ink)
                .focused($isSearching)
                .onExitCommand { search = "" }
        }
        .padding(.horizontal, 10)
        .frame(width: 240, height: 34)
        .controlSurface(Theme.card, border: isSearching ? Theme.accent : Theme.line)
        .onTapGesture { isSearching = true }
        .background {
            Button("Search") { isSearching = true }.keyboardShortcut("f").opacity(0).accessibilityHidden(true)
        }
    }

    private static func name(of day: Date) -> String {
        if Calendar.current.isDateInToday(day) { return "Today" }
        if Calendar.current.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    private func controls(for dictation: Dictation, fillsWidth: Bool = false) -> DictationControls {
        DictationControls(
            dictation: dictation,
            isRetrying: controller.retrying == dictation.id,
            fillsWidth: fillsWidth,
            player: player,
            onPlay: { player.toggle(dictation.id, at: history.recording(of: dictation.id)) },
            onRetry: { Task { await controller.retry(dictation) } },
            onDelete: {
                if player.playing == dictation.id { player.stop() }
                try? history.delete(dictation.id)
            })
    }
}

/// One dictation beside the list, large enough to read.
private struct DictationDetail: View {
    let dictation: Dictation
    let controls: DictationControls

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                Image(nsImage: AppIcon.of(dictation.bundleID)).resizable().frame(width: 40, height: 40)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(dictation.app).font(Theme.font(15, .semibold)).foregroundStyle(Theme.ink)
                    Text(facts).font(Theme.font(13)).foregroundStyle(Theme.soft)
                }
            }
            .padding(EdgeInsets(top: 22, leading: 28, bottom: 20, trailing: 28))
            Hairline()
            ScrollView {
                Text(dictation.text ?? "Not transcribed yet")
                    .font(Theme.font(20)).lineSpacing(8)
                    .foregroundStyle(dictation.text == nil ? Theme.soft : Theme.ink)
                    .textSelection(.enabled)
                    // About 75 letters a line.
                    .frame(maxWidth: 720, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(28)
            }
            Hairline()
            controls
                // A new dictation must not show the last one's "copied" mark.
                .id(dictation.id)
                .padding(EdgeInsets(top: 18, leading: 24, bottom: 18, trailing: 20))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .groupedCard()
    }

    private var facts: String {
        let date = dictation.date.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute())
        guard let words = dictation.text?.wordCount else { return date }
        return "\(date)  ·  \(words.formatted()) \(words == 1 ? "word" : "words")"
    }
}
