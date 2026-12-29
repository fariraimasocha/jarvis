import ServiceManagement
import SwiftUI

struct SettingsView: View {
    let model: AppModel
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginProblem: String?
    @State private var isConfirmingDelete = false
    @State private var deleteProblem: String?

    private var isBusy: Bool { model.controller.phase != .idle || model.controller.retrying != nil }

    var body: some View {
        PageLayout(page: .settings) {
        } content: { size in
            if size.isWide {
                HStack(alignment: .top, spacing: 24) {
                    VStack(spacing: 28) { dictation; voiceModel }
                    VStack(spacing: 28) { permissions; app; storage }
                }
            } else {
                VStack(spacing: 28) { dictation; voiceModel; permissions; app; storage }
            }
        }
        .confirmationDialog("Delete all dictations?", isPresented: $isConfirmingDelete) {
            Button("Delete all", role: .destructive, action: deleteAll)
        } message: {
            Text("The text and the recordings are deleted from this Mac. This can’t be undone.")
        }
        .task {
            while !Task.isCancelled {
                model.refreshPermissions()
                model.models.refresh()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private var dictation: some View {
        @Bindable var preferences = model.preferences
        return CardSection(title: "Dictation") {
            row("Shortcut key") { ChoiceMenu(title: "Shortcut key", choice: $preferences.key, name: \.name) }
            Hairline()
            row("How it works", preferences.mode.detail) {
                ChoiceMenu(title: "How it works", choice: $preferences.mode, name: \.name)
            }
            Hairline()
            row("Sounds", "A soft click when recording starts and stops") {
                Toggle("Sounds", isOn: $preferences.sounds).toggleStyle(SwitchStyle())
            }
        }
    }

    private var voiceModel: some View {
        CardSection(title: "Voice model") {
            row("Whisper large v3 turbo", model.models.detail) { ModelControl(models: model.models) }
        }
    }

    private var permissions: some View {
        CardSection(title: "Permissions") {
            permission("Microphone", "Hears you while you dictate", model.permissions.microphone == .authorized) {
                Task { await model.permissions.askForMicrophone() }
            }
            Hairline()
            permission(
                "Accessibility", "Notices your shortcut key and pastes your text", model.permissions.accessibility,
                model.permissions.askForAccessibility)
        }
    }

    private var app: some View {
        CardSection(title: "App") {
            row("Open at login", loginProblem ?? "Ready to dictate as soon as your Mac starts") {
                Toggle("Open at login", isOn: Binding(get: { opensAtLogin }, set: { setOpensAtLogin($0) }))
                    .toggleStyle(SwitchStyle())
            }
        }
    }

    private var storage: some View {
        CardSection(title: "Storage") {
            row("Recordings", deleteProblem ?? used) {
                Button("Delete all") { isConfirmingDelete = true }
                    .buttonStyle(QuietButton())
                    .disabled(model.history.dictations.isEmpty || isBusy)
            }
        }
    }

    private var used: String {
        let count = model.history.dictations.count
        guard count > 0 else { return "Nothing saved" }
        let size = model.history.size.formatted(.byteCount(style: .file))
        return "\(count.formatted()) \(count == 1 ? "dictation" : "dictations"), \(size) on this Mac"
    }

    private func deleteAll() {
        // A dictation may have started while the question was open.
        guard !isBusy else { return }
        do {
            try model.history.deleteAll()
            deleteProblem = nil
        } catch {
            deleteProblem = error.localizedDescription
        }
    }

    private func setOpensAtLogin(_ isOn: Bool) {
        let service = SMAppService.mainApp
        loginProblem = nil
        do {
            try isOn ? service.register() : service.unregister()
        } catch {
            loginProblem = error.localizedDescription
        }
        if isOn, service.status == .requiresApproval {
            loginProblem = "Allow Jarvis in System Settings, under Login Items"
            SMAppService.openSystemSettingsLoginItems()
        }
        opensAtLogin = service.status == .enabled
    }

    private func permission(_ title: String, _ detail: String, _ isAllowed: Bool, _ ask: @escaping () -> Void) -> some View {
        row(title, detail) {
            if isAllowed {
                DoneMark(label: "Allowed")
            } else {
                Button("Allow", action: ask).buttonStyle(PrimaryButton())
            }
        }
    }

    private func row(_ title: String, _ detail: String? = nil, @ViewBuilder control: () -> some View) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(Theme.font(14, .medium)).foregroundStyle(Theme.ink)
                if let detail { Text(detail).font(Theme.font(12)).foregroundStyle(Theme.soft) }
            }
            Spacer(minLength: 16)
            control()
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .frame(minHeight: 58)
    }
}

private struct ChoiceMenu<Choice: CaseIterable & Hashable & Identifiable>: View where Choice.AllCases: RandomAccessCollection {
    let title: String
    @Binding var choice: Choice
    let name: KeyPath<Choice, String>

    var body: some View {
        Menu {
            Picker(title, selection: $choice) {
                ForEach(Choice.allCases) { Text($0[keyPath: name]).tag($0) }
            }
            .pickerStyle(.inline).labelsHidden()
        } label: {
            HStack(spacing: 8) {
                Text(choice[keyPath: name]).font(Theme.font(13)).foregroundStyle(Theme.ink)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 10)).foregroundStyle(Theme.soft)
            }
            .padding(.horizontal, 10)
            .frame(height: 30)
            .controlSurface(Theme.raised)
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
        .accessibilityLabel(title).accessibilityValue(choice[keyPath: name])
    }
}
