import SwiftUI

/// The overlay switches. The raw value is the name `overlays.js` knows.
enum Overlay: String, CaseIterable, Identifiable {
    case gaps, orderBlocks, structure, sweeps, equilibrium, sessions, setups

    /// One stored string, "gaps,sessions", so the chart can watch a single value.
    static let key = "overlays"
    static let defaults = "gaps,orderBlocks,structure"
    static let gapCandlesKey = "gapCandles"
    /// Its own switch, on by default even for choices saved before it existed.
    static let newsKey = "showsNews"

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
        case .setups: "TJR entry, stop, target (intraday)"
        }
    }
}

/// Sessions are shown unless hidden, so `hide:london` is what gets stored.
enum SessionChoice: String, CaseIterable, Identifiable {
    case asia, london
    case newYork = "ny_open"

    var id: Self { self }

    var title: String {
        switch self {
        case .asia: "Asia"
        case .london: "London"
        case .newYork: "NY open"
        }
    }

    var hiddenName: String { "hide:\(rawValue)" }
}

struct OverlayInspector: View {
    @AppStorage(Overlay.key) private var enabled = Overlay.defaults
    @AppStorage(Overlay.gapCandlesKey) private var gapCandles = 2
    @AppStorage(TrendTable.key) private var showsTrend = true
    @AppStorage(Overlay.newsKey) private var showsNews = true

    var body: some View {
        Form {
            Section("Overlays") {
                ForEach(Overlay.allCases) { overlay in
                    Toggle(overlay.title, isOn: isOn(overlay.rawValue))
                    if overlay == .gaps, isOn(overlay.rawValue).wrappedValue {
                        Picker("Gap across", selection: $gapCandles) {
                            Text("2 candles").tag(2)
                            Text("3 candles").tag(3)
                        }
                        .pickerStyle(.segmented)
                        .padding(.leading, 18)
                    }
                    if overlay == .sessions, isOn(overlay.rawValue).wrappedValue {
                        ForEach(SessionChoice.allCases) { session in
                            Toggle(session.title, isOn: isShown(session))
                                .padding(.leading, 18)
                        }
                    }
                    if overlay == .sweeps, isOn(overlay.rawValue).wrappedValue {
                        Toggle("Also plain swing levels", isOn: isOn("swingSweeps"))
                            .padding(.leading, 18)
                    }
                }
                Toggle("News releases", isOn: $showsNews)
                Toggle("Trend table", isOn: $showsTrend)
            }
            OverlayColorPickers()
            Section("Overlay history") {
                HistoryPicker()
            }
        }
        .formStyle(.grouped)
        .toggleStyle(KnobSwitch())
    }

    private func isShown(_ session: SessionChoice) -> Binding<Bool> {
        let hidden = isOn(session.hiddenName)
        return Binding {
            !hidden.wrappedValue
        } set: {
            hidden.wrappedValue = !$0
        }
    }

    private func isOn(_ name: String) -> Binding<Bool> {
        Binding {
            Overlay.names(in: enabled).contains(name)
        } set: { isOn in
            var names = Set(Overlay.names(in: enabled))
            if isOn { names.insert(name) } else { names.remove(name) }
            enabled = names.sorted().joined(separator: ",")
        }
    }
}
