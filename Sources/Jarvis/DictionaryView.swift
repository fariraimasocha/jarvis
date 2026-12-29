import SwiftUI

struct DictionaryView: View {
    private enum Field { case heard, written }

    let preferences: Preferences
    @State private var heard = ""
    @State private var written = ""
    @FocusState private var focus: Field?

    private var entry: Replacement? { Replacement(heard: heard, written: written) }

    var body: some View {
        PageLayout(page: .dictionary) {
        } content: { size in
            if size.isWide {
                HStack(alignment: .top, spacing: 24) {
                    words
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Add a word").font(Theme.font(16, .semibold)).foregroundStyle(Theme.ink)
                        explanation.padding(.bottom, 6)
                        input("Jarvis hears", $heard, .heard)
                        input("Write instead", $written, .written)
                        addButton.padding(.top, 4)
                    }
                    .onSubmit(add)
                    .padding(20)
                    .frame(width: 340, alignment: .leading)
                    .groupedCard()
                }
            } else {
                explanation
                HStack(spacing: 10) {
                    input("Jarvis hears", $heard, .heard)
                    arrow
                    input("Write instead", $written, .written)
                    addButton
                }
                .onSubmit(add)
                words
            }
        }
    }

    private var explanation: some View {
        Text("When Jarvis hears a word wrong every time, tell it once what to write.")
            .font(Theme.font(14)).lineSpacing(3).foregroundStyle(Theme.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var addButton: some View {
        Button("Add", action: add).buttonStyle(PrimaryButton()).disabled(entry == nil)
    }

    @ViewBuilder private var words: some View {
        if preferences.replacements.isEmpty {
            EmptyMessage(
                title: "No words yet",
                detail: "Good for names, products and places.\nFor example, “cloud code” becomes “Claude Code”.")
        } else {
            VStack(spacing: 0) {
                ForEach(preferences.replacements) { replacement in
                    if replacement != preferences.replacements.first { Hairline() }
                    row(replacement)
                }
            }
            .groupedCard()
        }
    }

    private var arrow: some View {
        Image(systemName: "arrow.right").font(.system(size: 12)).foregroundStyle(Theme.soft).accessibilityHidden(true)
    }

    private func input(_ title: String, _ text: Binding<String>, _ field: Field) -> some View {
        TextField(title, text: text, prompt: Text(title).foregroundStyle(Theme.soft))
            .textFieldStyle(.plain).font(Theme.font(13)).foregroundStyle(Theme.ink)
            .focused($focus, equals: field)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .controlSurface(Theme.card, border: focus == field ? Theme.accent : Theme.strongLine)
            .onTapGesture { focus = field }
    }

    private func row(_ replacement: Replacement) -> some View {
        HStack(spacing: 12) {
            Text(replacement.heard).foregroundStyle(Theme.secondary).frame(width: 220, alignment: .leading)
            arrow
            Text(replacement.written).fontWeight(.medium).foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button { preferences.remove(replacement) } label: { Image(systemName: "trash") }
                .buttonStyle(IconButton()).help("Delete").accessibilityLabel("Delete \(replacement.heard)")
        }
        .font(Theme.font(14)).lineLimit(1)
        .padding(.leading, 18).padding(.trailing, 10)
        .frame(height: 50)
    }

    private func add() {
        // Return in the first field moves on to the second.
        guard let entry else { return focus = heard.isEmpty ? .heard : .written }
        preferences.add(entry)
        heard = ""
        written = ""
        focus = .heard
    }
}
