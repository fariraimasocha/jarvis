import AppKit
import SwiftUI

/// Colours and type from the "Jarvis v3" page of design/Jarvis.zob.
enum Theme {
    static let background = Color(hex: 0x0B0D10)
    static let sidebar = Color(hex: 0x0F1216)
    static let card = Color(hex: 0x12151A)
    static let raised = Color(hex: 0x191D24)
    static let selected = Color(hex: 0x1F242D)
    static let line = Color(hex: 0x1E232B)
    static let strongLine = Color(hex: 0x2A303A)
    static let ink = Color(hex: 0xF5F6F8)
    static let secondary = Color(hex: 0xA2AAB8)
    static let soft = Color(hex: 0x7D8696)
    /// The one colour: today, what is selected, and what is playing.
    static let accent = Color(hex: 0x8DB2F2)
    static let track = Color(hex: 0x181C22)
    static let chartBar = Color(hex: 0x414B5C)
    static let quietBar = Color(hex: 0x4A5260)
    static let liveBar = Color(hex: 0xD5DAE3)
    static let danger = Color(hex: 0xF0584F)
    static let success = Color(hex: 0x4CC38A)

    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .custom("Onest", size: size).weight(weight)
    }

    static func clock(_ time: TimeInterval) -> String {
        Duration.seconds(time.rounded(.down)).formatted(.time(pattern: .minuteSecond))
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

struct Waveform: View {
    private static let barWidth: CGFloat = 3
    private static let gap: CGFloat = 2
    private static let fadedBars = 12.0

    let levels: [Float]
    var color = Theme.ink
    /// How much has been played, 0...1. Bars after it are quiet.
    var progress = 1.0
    /// Old sound fades out on the left while recording.
    var fades = false
    /// Spreads the bars over the width there is.
    var fillsWidth = false

    var body: some View {
        Canvas { context, size in
            let step = fillsWidth ? (size.width - Self.barWidth) / CGFloat(max(1, levels.count - 1)) : Self.barWidth + Self.gap
            for (index, level) in levels.enumerated() {
                let height = max(Self.barWidth, CGFloat(level) * size.height)
                let x = CGFloat(index) * step
                let bar = CGRect(x: x, y: (size.height - height) / 2, width: Self.barWidth, height: height)
                let played = Double(index) < progress * Double(levels.count)
                context.opacity = fades ? min(1, Double(index + 1) / Self.fadedBars) : 1
                context.fill(
                    Path(roundedRect: bar, cornerRadius: Self.barWidth / 2),
                    with: .color(played ? color : Theme.quietBar))
            }
        }
        .frame(width: fillsWidth ? nil : CGFloat(levels.count) * (Self.barWidth + Self.gap) - Self.gap)
        .accessibilityHidden(true)
    }
}

struct LoadingRing: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation) { timeline in
            let turn = reduceMotion ? 4.0 : 0.9
            let part = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: turn) / turn
            Circle()
                .trim(from: 0, to: 0.75)
                .stroke(Theme.secondary, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                .rotationEffect(.degrees(part * 360))
        }
        .frame(width: 13, height: 13)
        .accessibilityLabel("Working")
    }
}

struct PrimaryButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(13, .semibold))
            .foregroundStyle(isEnabled ? Theme.background : Theme.soft)
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(isEnabled ? Theme.ink.opacity(configuration.isPressed ? 0.8 : 1) : Theme.raised, in: .rect(cornerRadius: 8))
    }
}

/// Small icon buttons that light up under the pointer.
struct IconButton: ButtonStyle {
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13))
            .foregroundStyle(hovering ? Theme.ink : Theme.secondary)
            .frame(width: 28, height: 28)
            .background(hovering ? Theme.strongLine : .clear, in: .rect(cornerRadius: 7))
            .contentShape(.rect)
            .onHover { hovering = $0 }
    }
}

struct QuietButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(13, .medium))
            .foregroundStyle(isEnabled ? Theme.ink : Theme.soft)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .controlSurface(Theme.raised)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// The system switch draws a white knob, which disappears on this app's white.
struct SwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            Capsule().fill(configuration.isOn ? Theme.accent : Theme.strongLine)
                .frame(width: 36, height: 20)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle().fill(configuration.isOn ? Theme.background : Theme.secondary).padding(2)
                }
                .animation(.easeOut(duration: 0.15), value: configuration.isOn)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

struct KeyCap: View {
    let key: ShortcutKey

    var body: some View {
        Text(key.symbol)
            .font(Theme.font(12, .medium)).foregroundStyle(Theme.ink)
            .padding(.horizontal, 7).frame(height: 22)
            .background(Theme.raised, in: .rect(cornerRadius: 6))
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.strongLine) }
            .accessibilityLabel("\(key.name) key")
    }
}

/// A small title above a card.
struct CardSection<Content: View>: View {
    let title: String
    /// Takes the height of what is beside it.
    var fills = false
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(Theme.font(13, .medium)).foregroundStyle(Theme.secondary)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { content }
                .frame(maxWidth: .infinity, maxHeight: fills ? .infinity : nil, alignment: .top)
                .groupedCard()
        }
    }
}

struct Hairline: View {
    var body: some View { Theme.line.frame(height: 1) }
}

extension View {
    /// The box around inputs, menus and quiet buttons.
    func controlSurface(_ fill: Color, border: Color = Theme.strongLine) -> some View {
        background(fill, in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(border) }
            .contentShape(.rect)
    }

    /// Rows that belong together, on one surface.
    func groupedCard() -> some View {
        background(Theme.card)
            .clipShape(.rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line) }
    }

    /// The floating black capsule.
    func pillSurface() -> some View {
        padding(.horizontal, 18)
            .frame(height: 44)
            .background(Theme.background, in: .rect(cornerRadius: 22, style: .circular))
            .overlay { RoundedRectangle(cornerRadius: 22, style: .circular).strokeBorder(.white.opacity(0.14)) }
            .shadow(color: .black.opacity(0.4), radius: 12, y: 6)
    }
}
