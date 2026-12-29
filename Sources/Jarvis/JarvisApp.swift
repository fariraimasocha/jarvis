import SwiftUI

@main
struct JarvisApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var model = AppModel()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        Window("Jarvis", id: "main") { MainView(model: model) }
            .windowStyle(.hiddenTitleBar)
            .defaultSize(width: 940, height: 660)
            .commands {
                CommandGroup(replacing: .appSettings) {
                    Button("Settings…") { open(.settings) }.keyboardShortcut(",")
                }
                CommandGroup(before: .sidebar) {
                    ForEach(Array(Page.allCases.enumerated()), id: \.element) { index, page in
                        Button(page.name) { open(page) }.keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
                    }
                    Divider()
                }
            }
        MenuBarExtra("Jarvis", systemImage: "waveform") {
            Button("Open Jarvis") { open(model.page) }
            Button("Settings…") { open(.settings) }
            Divider()
            Button("Quit Jarvis") { NSApp.terminate(nil) }.keyboardShortcut("q")
        }
    }

    private func open(_ page: Page) {
        model.page = page
        openWindow(id: "main")
        NSApp.activate()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static var beforeQuit: (() async -> Void)?

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let beforeQuit = Self.beforeQuit else { return .terminateNow }
        Task {
            await beforeQuit()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    /// Closing the window keeps dictation available.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

/// Creates the parts and connects them.
@MainActor @Observable
final class AppModel {
    var page = Page.home
    let preferences = Preferences()
    let permissions = Permissions()
    let models: ModelStore
    let history: History
    let controller: DictationController
    private let hotkeys: HotkeyMonitor
    private let pill: PillPanel

    /// Stays true once setup is done. Settings shows a permission that is taken away later.
    private(set) var isReady = false
    private var canStart: Bool {
        permissions.microphone == .authorized && permissions.accessibility && models.status == .ready
    }

    init() {
        let support = URL.applicationSupportDirectory.appending(path: "Jarvis")
        let models = ModelStore(directory: support.appending(path: "models"))
        let transcriber = Transcriber(
            speechModel: models.location(of: .speech), voiceActivityModel: models.location(of: .voiceActivity))
        do {
            history = try History(directory: support.appending(path: "dictations"))
        } catch {
            fatalError("Jarvis cannot use its folder at \(support.path): \(error)")
        }
        let controller = DictationController(preferences: preferences, history: history, transcriber: transcriber)
        self.models = models
        self.controller = controller
        hotkeys = HotkeyMonitor(
            preferences: preferences, phase: { controller.phase }, onCommand: controller.perform)
        pill = PillPanel(controller: controller)
        AppDelegate.beforeQuit = controller.shutDown
        isReady = canStart
        Task { await waitUntilReady() }
    }

    private func waitUntilReady() async {
        while !canStart {
            try? await Task.sleep(for: .seconds(1))
            permissions.refresh()
        }
        isReady = true
        hotkeys.start()
    }

    func refreshPermissions() {
        let wasAllowed = permissions.accessibility
        permissions.refresh()
        if permissions.accessibility, !wasAllowed { hotkeys.start() }
    }
}
