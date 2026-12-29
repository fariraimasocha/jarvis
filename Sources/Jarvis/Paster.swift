import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// Puts text into the focused input of whichever app is in front.
@MainActor
enum Paster {
    enum Outcome { case pasted, copiedOnly }

    /// Apps read the clipboard a moment after ⌘V arrives. Restoring sooner would paste the old contents.
    private static let restoreDelay: Duration = .milliseconds(600)
    private static let transient = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

    static func paste(_ text: String) -> Outcome {
        let pasteboard = NSPasteboard.general
        // Password fields turn on secure input, which drops keystrokes from other apps.
        guard AXIsProcessTrusted(), !IsSecureEventInputEnabled() else {
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)
            return .copiedOnly
        }

        let saved = snapshot(of: pasteboard)
        pasteboard.clearContents()
        pasteboard.setString(spaced(text, after: characterBeforeCaret()), forType: .string)
        pasteboard.setString("", forType: transient)
        let ours = pasteboard.changeCount
        pressCommandV()

        Task {
            try? await Task.sleep(for: restoreDelay)
            // Something newer was copied in the meantime: that wins.
            guard pasteboard.changeCount == ours else { return }
            pasteboard.clearContents()
            pasteboard.writeObjects(saved)
        }
        return .pasted
    }

    /// Two dictations in a row must not run into each other.
    nonisolated static func spaced(_ text: String, after previous: Character?) -> String {
        guard let previous, !previous.isWhitespace, !"([{\"'“‘/".contains(previous) else { return text }
        return " " + text
    }

    private static func snapshot(of pasteboard: NSPasteboard) -> [NSPasteboardItem] {
        (pasteboard.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) { copy.setData(data, forType: type) }
            }
            return copy
        }
    }

    private static func pressCommandV() {
        let source = CGEventSource(stateID: .privateState)
        for down in [true, false] {
            // ponytail: the V of QWERTY layouts. Look the key up with UCKeyTranslate to support Dvorak.
            let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: down)
            event?.flags = .maskCommand
            event?.post(tap: .cgSessionEventTap)
        }
    }

    /// Nil when the caret is at the start, or when the app does not say.
    private static func characterBeforeCaret() -> Character? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.1)
        guard let focused = attribute(kAXFocusedUIElementAttribute, of: system),
              CFGetTypeID(focused) == AXUIElementGetTypeID() else { return nil }
        let element = focused as! AXUIElement
        AXUIElementSetMessagingTimeout(element, 0.1)
        guard let selection = attribute(kAXSelectedTextRangeAttribute, of: element),
              CFGetTypeID(selection) == AXValueGetTypeID() else { return nil }
        var range = CFRange()
        guard AXValueGetValue(selection as! AXValue, .cfRange, &range), range.location > 0 else { return nil }
        var before = CFRange(location: range.location - 1, length: 1)
        guard let parameter = AXValueCreate(.cfRange, &before) else { return nil }
        var result: CFTypeRef?
        AXUIElementCopyParameterizedAttributeValue(
            element, kAXStringForRangeParameterizedAttribute as CFString, parameter, &result)
        return (result as? String)?.first
    }

    private static func attribute(_ name: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return value
    }
}
