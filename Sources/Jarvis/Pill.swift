import AppKit
import SwiftUI

/// The floating recorder. It never takes focus, so the text cursor stays where it was.
@MainActor
final class PillPanel {
    private static let size = NSSize(width: 520, height: 88)
    private static let bottomGap: CGFloat = 8

    private let panel: NSPanel
    private let controller: DictationController

    init(controller: DictationController) {
        self.controller = controller
        panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: Self.size), styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = NSHostingView(rootView: PillView(controller: controller))
        follow()
    }

    private func follow() {
        withObservationTracking {
            controller.isShowing ? show() : hideAfterAnimation()
        } onChange: { [weak self] in
            Task { @MainActor in self?.follow() }
        }
    }

    private func show() {
        guard !panel.isVisible, let screen = NSScreen.main else { return }
        let area = screen.visibleFrame
        panel.setFrameOrigin(NSPoint(x: area.midX - Self.size.width / 2, y: area.minY + Self.bottomGap))
        panel.orderFrontRegardless()
    }

    private func hideAfterAnimation() {
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            if !controller.isShowing { panel.orderOut(nil) }
        }
    }
}

struct PillView: View {
    let controller: DictationController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if controller.isShowing {
                HStack(spacing: 12) { content }
                    .pillSurface()
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.85).combined(with: .opacity).combined(with: .offset(y: 12)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.spring(duration: 0.28, bounce: 0.18), value: controller.isShowing)
        .animation(.spring(duration: 0.28, bounce: 0), value: controller.phase)
        .environment(\.colorScheme, .dark)
    }

    @ViewBuilder private var content: some View {
        switch controller.phase {
        case .recording, .transcribing:
            let recording = controller.phase == .recording
            ZStack {
                if recording { Circle().fill(Theme.danger).frame(width: 8, height: 8) } else { LoadingRing() }
            }
            .frame(width: 13)
            // One waveform for both states, so the bars dim in place instead of being replaced.
            Waveform(levels: controller.levels, color: recording ? Theme.liveBar : Theme.quietBar, fades: true)
                .frame(height: 26)
            Text(recording ? Theme.clock(controller.elapsed) : "Transcribing")
                .font(Theme.font(13, .medium)).monospacedDigit().foregroundStyle(Theme.secondary)
        case .idle:
            if let notice = controller.notice {
                Image(systemName: notice.icon).font(.system(size: 13))
                    .foregroundStyle(notice == .nothingHeard ? Theme.secondary : Theme.danger)
                Text(notice.message).font(Theme.font(13)).foregroundStyle(Theme.ink).lineLimit(1)
            }
        }
    }
}
