import SwiftUI

/// The overlay switches. The raw value is the name `overlays.js` knows.
enum Overlay: String, CaseIterable, Identifiable {
    case gaps, orderBlocks, structure, sweeps, equilibrium, sessions

    /// One stored string, "gaps,sessions", so the chart can watch a single value.
    static let key = "overlays"
    static let defaults = "gaps,orderBlocks,structure"

    static func names(in stored: String) -> [String] {
        stored.split(separator: ",").map(String.init)
    }

    var id: Self { self }

    var title: String {
        switch self {
        case .gaps: "Fair value gaps"
        case .orderBlocks: "Order blocks"
        case .structure: "Structure"
        case .sweeps: "Liquidity sweeps"
        case .equilibrium: "Equilibrium"
        case .sessions: "Sessions (intraday)"
        }
    }
}

struct OverlayInspector: View {
    @AppStorage(Overlay.key) private var enabled = Overlay.defaults
    @AppStorage(TrendTable.key) private var showsTrend = true

    var body: some View {
        Form {
            Section("Overlays") {
                ForEach(Overlay.allCases) { overlay in
                    Toggle(overlay.title, isOn: isOn(overlay))
                }
                Toggle("Trend table", isOn: $showsTrend)
            }
            Section("Overlay history") {
                HistoryPicker()
            }
        }
        .formStyle(.grouped)
    }

    private func isOn(_ overlay: Overlay) -> Binding<Bool> {
        Binding {
            Overlay.names(in: enabled).contains(overlay.rawValue)
        } set: { isOn in
            var names = Set(Overlay.names(in: enabled))
            if isOn { names.insert(overlay.rawValue) } else { names.remove(overlay.rawValue) }
            enabled = names.sorted().joined(separator: ",")
        }
    }
}
