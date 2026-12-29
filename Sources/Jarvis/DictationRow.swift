import AppKit
import SwiftUI

/// One dictation: the app it went to, the words and the time. The open one also shows its controls.
struct DictationRow<Controls: View>: View {
    let dictation: Dictation
    var isSelected = false
    var showsControls = false
    let onSelect: () -> Void
    @ViewBuilder var controls: Controls

    @State private var hovering = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(nsImage: AppIcon.of(dictation.bundleID)).resizable().frame(width: 32, height: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(dictation.text ?? "Not transcribed yet")
                        .font(Theme.font(14)).lineSpacing(3)
                        .foregroundStyle(dictation.text == nil ? Theme.soft : Theme.ink)
                        .lineLimit(showsControls ? nil : 2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(dictation.app)  ·  \(dictation.date.formatted(date: .omitted, time: .shortened))")
                        .font(Theme.font(12)).foregroundStyle(Theme.soft)
                }
                if showsControls { controls }
            }
        }
        .padding(EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
        .background(isSelected ? Theme.raised : hovering ? Theme.raised.opacity(0.5) : .clear)
        .contentShape(.rect)
        .onHover { hovering = $0 }
        .onTapGesture(perform: onSelect)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction(named: "Open", onSelect)
    }
}

struct DictationControls: View {
    let dictation: Dictation
    let isRetrying: Bool
    /// Stretches the waveform, for the page that shows one dictation.
    var fillsWidth = false
    let player: Player
    let onPlay: () -> Void
    let onRetry: () -> Void
    let onDelete: () -> Void

    @State private var copied = false

    var body: some View {
        HStack(spacing: 12) {
            let isPlaying = player.playing == dictation.id
            Button(action: onPlay) {
                Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                    .font(.system(size: 11)).foregroundStyle(Theme.background)
                    .frame(width: 30, height: 30).background(Theme.ink, in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? "Stop" : "Play")
            TimelineView(.animation(paused: !isPlaying)) { _ in
                Waveform(levels: dictation.levels, color: isPlaying ? Theme.accent : Theme.secondary, progress: isPlaying ? player.progress : 1, fillsWidth: fillsWidth)
            }
            .frame(height: fillsWidth ? 40 : 24)
            Text(Theme.clock(dictation.duration)).font(Theme.font(12)).foregroundStyle(Theme.soft)
            if !fillsWidth { Spacer() }
            HStack(spacing: 4) {
                if let text = dictation.text {
                    Button { copy(text) } label: {
                        Image(systemName: copied ? "checkmark" : "square.on.square").contentTransition(.symbolEffect(.replace))
                    }
                    .help("Copy").accessibilityLabel(copied ? "Copied" : "Copy")
                } else if isRetrying {
                    LoadingRing().frame(width: 28, height: 28)
                } else {
                    Button("Try again", action: onRetry).buttonStyle(PrimaryButton())
                }
                Button(action: onDelete) { Image(systemName: "trash") }
                    .help("Delete the text and the recording").accessibilityLabel("Delete")
            }
            .buttonStyle(IconButton())
        }
    }

    private func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }
}

/// The icon of the app a dictation went to. Asking the system on every redraw makes scrolling stutter.
@MainActor
enum AppIcon {
    private static var cache: [String: NSImage] = [:]

    static func of(_ bundleID: String?) -> NSImage {
        let id = bundleID ?? ""
        if let icon = cache[id] { return icon }
        let icon = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
            .map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSWorkspace.shared.icon(for: .application)
        cache[id] = icon
        return icon
    }
}
