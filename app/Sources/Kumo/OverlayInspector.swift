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
    @AppStorage(OverlayRange.key) private var range = OverlayRange.halfYear
    @AppStorage(OverlayRange.fromKey) private var from = Date.now.timeIntervalSince1970
    @AppStorage(OverlayRange.toKey) private var to = Date.now.timeIntervalSince1970

    var body: some View {
        Form {
            Section("Overlays") {
                ForEach(Overlay.allCases) { overlay in
                    Toggle(overlay.title, isOn: isOn(overlay))
                }
                Toggle("Trend table", isOn: $showsTrend)
            }
            Section("Overlay history") {
                Picker("Show", selection: $range) {
                    ForEach(OverlayRange.allCases) { Text($0.title) }
                }
                if range == .custom {
                    DatePicker("From", selection: date($from), displayedComponents: .date)
                    DatePicker("To", selection: date($to), displayedComponents: .date)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func date(_ seconds: Binding<Double>) -> Binding<Date> {
        Binding {
            Date(timeIntervalSince1970: seconds.wrappedValue)
        } set: {
            seconds.wrappedValue = $0.timeIntervalSince1970
        }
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
