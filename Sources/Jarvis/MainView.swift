import AppKit
import SwiftUI

enum Page: CaseIterable {
    case home, history, dictionary, settings

    var name: String {
        switch self {
        case .home: "Home"
        case .history: "History"
        case .dictionary: "Dictionary"
        case .settings: "Settings"
        }
    }

    var icon: String {
        switch self {
        case .home: "house"
        case .history: "clock.arrow.circlepath"
        case .dictionary: "character.book.closed"
        case .settings: "gearshape"
        }
    }
}

struct MainView: View {
    private static let wideWindow: CGFloat = 1160

    @Bindable var model: AppModel
    @State private var selected: UUID?
    @State private var isFullScreen = false

    var body: some View {
        GeometryReader { window in
            HStack(spacing: 0) {
                Sidebar(
                    page: $model.page, preferences: model.preferences, isReady: model.isReady,
                    width: window.size.width >= Self.wideWindow ? 232 : 200, hasWindowButtons: !isFullScreen)
                Theme.line.frame(width: 1)
                page.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .ignoresSafeArea()
        .frame(minWidth: 760, maxWidth: .infinity, minHeight: 480, maxHeight: .infinity)
        .background(Theme.background)
        .preferredColorScheme(.dark)
        // The window can also open in full screen, which sends no notification in time.
        .onAppear { isFullScreen = NSApp.windows.contains { $0.styleMask.contains(.fullScreen) } }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willEnterFullScreenNotification)) { _ in isFullScreen = true }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willExitFullScreenNotification)) { _ in isFullScreen = false }
    }

    @ViewBuilder private var page: some View {
        switch model.page {
        case .home where !model.isReady:
            GeometryReader { area in
                ScrollView {
                    SetupView(permissions: model.permissions, models: model.models).frame(minHeight: area.size.height)
                }
            }
        case .home:
            HomeView(history: model.history, preferences: model.preferences) { dictation in
                selected = dictation?.id
                model.page = .history
            }
        case .history:
            HistoryView(history: model.history, controller: model.controller, selected: $selected)
        case .dictionary:
            DictionaryView(preferences: model.preferences)
        case .settings:
            SettingsView(model: model)
        }
    }
}

struct Sidebar: View {
    @Binding var page: Page
    let preferences: Preferences
    var isReady = true
    var width: CGFloat = 200
    var hasWindowButtons = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "waveform").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.accent)
                    .frame(width: 18)
                Text("Jarvis").font(Theme.font(15, .semibold)).foregroundStyle(Theme.ink)
            }
            .padding(EdgeInsets(top: hasWindowButtons ? 48 : 30, leading: 20, bottom: 18, trailing: 20))
            .accessibilityHidden(true)
            VStack(spacing: 4) {
                ForEach(Page.allCases, id: \.self) { item in
                    Button { page = item } label: { Label(item.name, systemImage: item.icon) }
                        .buttonStyle(NavigationButton(isSelected: item == page))
                }
            }
            .padding(.horizontal, 10)
            Spacer()
            HStack(spacing: 8) {
                if isReady {
                    KeyCap(key: preferences.key)
                    Text("\(preferences.mode.name) to talk").font(Theme.font(12)).foregroundStyle(Theme.soft)
                } else {
                    Text("Finish setup to dictate").font(Theme.font(12)).foregroundStyle(Theme.soft)
                }
            }
            .lineLimit(1)
            .padding(EdgeInsets(top: 14, leading: 18, bottom: 20, trailing: 10))
            .accessibilityElement(children: .combine)
        }
        .frame(width: width)
        .background(Theme.sidebar)
    }
}

private struct NavigationButton: ButtonStyle {
    let isSelected: Bool
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.labelStyle(Row(isSelected: isSelected))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .frame(height: 34)
            .background(isSelected ? Theme.selected : hovering ? Theme.selected.opacity(0.5) : .clear, in: .rect(cornerRadius: 8))
            .contentShape(.rect)
            .onHover { hovering = $0 }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private struct Row: LabelStyle {
        let isSelected: Bool

        func makeBody(configuration: Configuration) -> some View {
            HStack(spacing: 10) {
                configuration.icon.font(.system(size: 13, weight: .medium)).frame(width: 18)
                    .foregroundStyle(isSelected ? Theme.accent : Theme.soft)
                configuration.title.font(Theme.font(13, .medium))
                    .foregroundStyle(isSelected ? Theme.ink : Theme.secondary)
            }
        }
    }
}

/// The room a page has. Large windows get columns instead of one narrow strip.
struct PageSize {
    let width: CGFloat
    let height: CGFloat

    var isWide: Bool { width >= 900 }
    var margin: CGFloat { isWide ? 40 : 32 }
    var maxWidth: CGFloat { isWide ? 1320 : 760 }
}

/// A title that stays put above content that scrolls.
struct PageLayout<Accessory: View, Content: View>: View {
    let page: Page
    /// In a large window the page fills the height and scrolls its own parts.
    var fillsWhenWide = false
    @ViewBuilder var accessory: Accessory
    @ViewBuilder var content: (PageSize) -> Content

    var body: some View {
        GeometryReader { area in
            let size = PageSize(width: area.size.width, height: area.size.height)
            VStack(spacing: 0) {
                HStack {
                    Text(page.name).font(Theme.font(size.isWide ? 28 : 24, .semibold)).tracking(-0.6)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    accessory
                }
                .frame(height: 36)
                .column(size)
                .padding(EdgeInsets(top: size.isWide ? 36 : 28, leading: 0, bottom: size.isWide ? 24 : 18, trailing: 0))
                if size.isWide, fillsWhenWide {
                    content(size).column(size).padding(.bottom, 32).frame(maxHeight: .infinity, alignment: .top)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) { content(size) }
                            .column(size)
                            .padding(.bottom, 32)
                    }
                    .clipped()
                }
            }
        }
    }
}

private extension View {
    func column(_ size: PageSize) -> some View {
        frame(maxWidth: size.maxWidth, alignment: .leading)
            .padding(.horizontal, size.margin)
            .frame(maxWidth: .infinity)
    }
}

/// Shown where a list would be.
struct EmptyMessage: View {
    let title: String
    let detail: String
    var fills = false

    var body: some View {
        VStack(spacing: 6) {
            Text(title).font(Theme.font(15, .medium)).foregroundStyle(Theme.ink)
            Text(detail).font(Theme.font(13)).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
        }
        .padding(.vertical, 40)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: fills ? .infinity : nil)
        .groupedCard()
    }
}
