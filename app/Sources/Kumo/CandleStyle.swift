import SwiftUI

/// Body, border and wick colors for rising and falling candles, as hex strings.
struct CandleStyle: Equatable, RawRepresentable {
    static let key = "candleStyle"

    /// In the order `chart.html` takes them.
    enum Part: Int, CaseIterable {
        case bodyUp, bodyDown, borderUp, borderDown, wickUp, wickDown
    }

    var colors: [String]

    init(up: String, down: String) {
        colors = [up, down, up, down, up, down]
    }

    init?(rawValue: String) {
        let colors = rawValue.split(separator: ",").map(String.init)
        guard colors.count == Part.allCases.count else { return nil }
        self.colors = colors
    }

    var rawValue: String { colors.joined(separator: ",") }

    subscript(part: Part) -> String {
        get { colors[part.rawValue] }
        set { colors[part.rawValue] = newValue }
    }

    static let blueBlack = CandleStyle(up: "#2962ff", down: "#131722")
    static let presets: [(name: String, style: CandleStyle)] = [
        ("Blue / Black", blueBlack),
        ("Green / Red", CandleStyle(up: "#089981", down: "#f23645")),
        ("Hollow", hollow),
    ]

    private static var hollow: CandleStyle {
        var style = CandleStyle(up: "#131722", down: "#131722")
        style[.bodyUp] = "#ffffff"
        return style
    }
}

extension Color {
    /// `#rrggbb` only, which is all `CandleStyle` stores.
    init(hex: String) {
        let value = UInt32(hex.dropFirst(), radix: 16) ?? 0
        self.init(
            .sRGB, red: Double(value >> 16 & 0xff) / 255, green: Double(value >> 8 & 0xff) / 255,
            blue: Double(value & 0xff) / 255)
    }

    var hex: String {
        guard let rgb = NSColor(self).usingColorSpace(.sRGB) else { return "#000000" }
        let byte = { (part: CGFloat) in Int((min(max(part, 0), 1) * 255).rounded()) }
        return String(
            format: "#%02x%02x%02x", byte(rgb.redComponent), byte(rgb.greenComponent),
            byte(rgb.blueComponent))
    }
}

struct CandleStyleEditor: View {
    @AppStorage(CandleStyle.key) private var style = CandleStyle.blueBlack

    var body: some View {
        Form {
            Section("Candles") {
                HStack {
                    ForEach(CandleStyle.presets, id: \.name) { preset in
                        Button(preset.name) { style = preset.style }
                    }
                }
                row("Body", up: .bodyUp, down: .bodyDown)
                row("Border", up: .borderUp, down: .borderDown)
                row("Wick", up: .wickUp, down: .wickDown)
            }
        }
        .formStyle(.grouped)
    }

    private func row(_ title: String, up: CandleStyle.Part, down: CandleStyle.Part) -> some View {
        LabeledContent(title) {
            ColorPicker("Up", selection: color(up), supportsOpacity: false)
            ColorPicker("Down", selection: color(down), supportsOpacity: false)
        }
    }

    private func color(_ part: CandleStyle.Part) -> Binding<Color> {
        Binding {
            Color(hex: style[part])
        } set: {
            style[part] = $0.hex
        }
    }
}
