import AVFoundation
import AppKit
import Observation

@MainActor @Observable
final class Permissions {
    private(set) var microphone = AVCaptureDevice.authorizationStatus(for: .audio)
    private(set) var accessibility = AXIsProcessTrusted()

    /// macOS does not announce changes to either permission, so they are read again.
    func refresh() {
        // Only real changes, so views that poll are not redrawn every second.
        let microphone = AVCaptureDevice.authorizationStatus(for: .audio)
        if microphone != self.microphone { self.microphone = microphone }
        let accessibility = AXIsProcessTrusted()
        if accessibility != self.accessibility { self.accessibility = accessibility }
    }

    func askForMicrophone() async {
        if microphone == .notDetermined {
            _ = await AVCaptureDevice.requestAccess(for: .audio)
            refresh()
        } else {
            openSettings("Privacy_Microphone")
        }
    }

    func askForAccessibility() {
        // Adds Jarvis to the list in System Settings and shows the system's own prompt.
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        openSettings("Privacy_Accessibility")
    }

    private func openSettings(_ pane: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
    }
}
