import SwiftUI

/// Colors the user can change, stored as hex strings in `Part` order.
struct OverlayColors: Equatable, RawRepresentable {
    static let key = "overlayColors"

    /// The raw value is the name the chart page knows.
    enum Part: String, CaseIterable, Identifiable {
        case takeProfit, stopLoss, gaps, orderBlocks, sweeps

        var id: Self { self }

        var title: String {
            switch self {
            case .takeProfit: "Take profit"
            case .stopLoss: "Stop loss"
            case .gaps: "Fair value gaps"
            case .orderBlocks: "Order blocks"
            case .sweeps: "Sweeps"
            }
        }

        var defaultHex: String {
            switch self {
            case .takeProfit: "#089981"
            case .stopLoss: "#f23645"
            case .gaps: "#00bcd4"
            case .orderBlocks: "#ff9800"
            case .sweeps: "#7e57c2"
            }
        }
    }

    private var hexes = Part.allCases.map(\.defaultHex)

    init() {}

    init?(rawValue: String) {
        let hexes = rawValue.split(separator: ",").map(String.init)
        guard hexes.count == Part.allCases.count else { return nil }
        self.hexes = hexes
    }

    var rawValue: String { hexes.joined(separator: ",") }

    var nameToHex: [String: String] {
        Dictionary(uniqueKeysWithValues: Part.allCases.map { ($0.rawValue, self[$0]) })
    }

    subscript(part: Part) -> String {
        get { hexes[Part.allCases.firstIndex(of: part) ?? 0] }
        set { hexes[Part.allCases.firstIndex(of: part) ?? 0] = newValue }
    }
}

struct OverlayColorPickers: View {
    @AppStorage(OverlayColors.key) private var colors = OverlayColors()

    var body: some View {
        Section("Colors") {
            ForEach(OverlayColors.Part.allCases) { part in
                ColorPicker(
                    part.title,
                    selection: Binding {
                        Color(hex: colors[part])
                    } set: {
                        colors[part] = $0.hex
                    }, supportsOpacity: false)
            }
            Button("Reset Colors") { colors = OverlayColors() }
        }
    }
}
