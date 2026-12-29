import SwiftUI

struct SetupView: View {
    let permissions: Permissions
    let models: ModelStore

    var body: some View {
        VStack(spacing: 28) {
            SamplePill()
            VStack(spacing: 8) {
                Text("Talk instead of typing")
                    .font(Theme.font(26, .semibold)).tracking(-0.5).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Jarvis writes what you say into any app. Nothing leaves this Mac.")
                    .font(Theme.font(14)).foregroundStyle(Theme.secondary)
            }
            VStack(spacing: 0) {
                step("mic", "Microphone", "Hears you while you dictate", done: permissions.microphone == .authorized) {
                    Button("Allow") { Task { await permissions.askForMicrophone() } }.buttonStyle(PrimaryButton())
                }
                Hairline()
                step("keyboard", "Accessibility", "Notices your shortcut key and pastes your text", done: permissions.accessibility) {
                    Button("Allow", action: permissions.askForAccessibility).buttonStyle(PrimaryButton())
                }
                Hairline()
                step("waveform", "Voice model", models.detail, done: models.status == .ready) { ModelControl(models: models) }
            }
            .groupedCard()
        }
        .frame(maxWidth: 620)
        .padding(EdgeInsets(top: 48, leading: 24, bottom: 32, trailing: 24))
        .frame(maxWidth: .infinity)
    }

    private func step(
        _ icon: String, _ title: String, _ detail: String, done: Bool, @ViewBuilder control: () -> some View
    ) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 15)).foregroundStyle(Theme.secondary)
                .frame(width: 36, height: 36).background(Theme.raised, in: .rect(cornerRadius: 9))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(Theme.font(14, .medium)).foregroundStyle(Theme.ink)
                Text(detail).font(Theme.font(13)).foregroundStyle(Theme.soft)
            }
            Spacer()
            if done {
                DoneMark(label: "Done")
            } else {
                control()
            }
        }
        .padding(EdgeInsets(top: 16, leading: 18, bottom: 16, trailing: 18))
    }
}

/// Shows what recording looks like before the microphone is allowed.
private struct SamplePill: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startedAt = Date.now

    var body: some View {
        TimelineView(.periodic(from: startedAt, by: reduceMotion ? 3600 : 0.05)) { timeline in
            let time = timeline.date.timeIntervalSince(startedAt)
            let step = Int(time / 0.05)
            HStack(spacing: 12) {
                Circle().fill(Theme.danger).frame(width: 8, height: 8)
                Waveform(levels: (0..<44).map { Self.level(at: $0 + step + 90) }, color: Theme.liveBar, fades: true)
                    .frame(height: 26)
                Text(Theme.clock(time)).font(Theme.font(13, .medium)).monospacedDigit().foregroundStyle(Theme.secondary)
            }
            .pillSurface()
        }
        .accessibilityHidden(true)
    }

    /// Words and pauses: a slow wave switches a fast one on and off.
    private static func level(at step: Int) -> Float {
        let x = Float(step)
        let word = max(0, sin(x * 0.19) + 0.35 * sin(x * 0.07 + 1))
        return min(1, word * (0.35 + 0.65 * abs(sin(x * 1.9) * cos(x * 0.83))))
    }
}

extension ModelStore {
    var detail: String {
        switch status {
        case .ready: "Downloaded, \(size). Works without internet."
        case .downloading: "Downloading \(size)"
        case .missing: "Not downloaded yet. \(size), once."
        case .failed(let reason): reason
        }
    }
}

/// Downloads the voice model and shows how far it is.
struct ModelControl: View {
    let models: ModelStore

    var body: some View {
        switch models.status {
        case .ready:
            DoneMark(label: "Downloaded")
        case .downloading(let progress):
            HStack(spacing: 10) {
                Capsule().fill(Theme.strongLine).frame(width: 100, height: 4)
                    .overlay(alignment: .leading) { Capsule().fill(Theme.accent).frame(width: 100 * progress) }
                Text(progress.formatted(.percent.precision(.fractionLength(0))))
                    .font(Theme.font(12)).monospacedDigit().foregroundStyle(Theme.secondary)
                    .frame(width: 34, alignment: .trailing)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Voice model download")
        case .missing, .failed:
            Button(models.status == .missing ? "Download" : "Try again") { Task { await models.download() } }
                .buttonStyle(PrimaryButton())
        }
    }
}

struct DoneMark: View {
    let label: String

    var body: some View {
        Image(systemName: "checkmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.success)
            .accessibilityLabel(label)
    }
}
