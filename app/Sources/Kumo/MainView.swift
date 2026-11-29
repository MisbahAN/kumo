import SwiftUI

enum Timeframe: String, CaseIterable, Identifiable {
    case m1 = "1m"
    case m5 = "5m"
    case m15 = "15m"
    case h1 = "1h"
    case h4 = "4h"
    case d1 = "1D"
    case w1 = "1W"
    case mo1 = "1M"

    var id: Self { self }
}

/// Watchlist, chart over a hideable results panel, inspector.
struct MainView: View {
    let status: String

    private let watchlist = ["NVDA", "MU", "ES=F", "NQ=F"]
    @State private var symbol: String? = "NVDA"
    @State private var timeframe = Timeframe.d1
    @AppStorage("showsInspector") private var showsInspector = true
    @AppStorage("showsResults") private var showsResults = false

    var body: some View {
        NavigationSplitView {
            List(watchlist, id: \.self, selection: $symbol) { Text($0) }
                .navigationSplitViewColumnWidth(min: 140, ideal: 180, max: 280)
        } detail: {
            VSplitView {
                ContentUnavailableView(
                    "No chart yet", systemImage: "chart.xyaxis.line", description: Text(status)
                )
                .frame(maxWidth: .infinity, minHeight: 300, maxHeight: .infinity)
                if showsResults {
                    ContentUnavailableView("No backtest results", systemImage: "tablecells")
                        .frame(maxWidth: .infinity, minHeight: 120, idealHeight: 220)
                }
            }
            .navigationTitle(symbol ?? "kumo")
            .toolbar {
                ToolbarItem {
                    Picker("Timeframe", selection: $timeframe) {
                        ForEach(Timeframe.allCases) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                }
                ToolbarSpacer()
                ToolbarItem {
                    Toggle(
                        "Results", systemImage: "rectangle.bottomthird.inset.filled",
                        isOn: $showsResults)
                }
                ToolbarItem {
                    Toggle("Inspector", systemImage: "sidebar.trailing", isOn: $showsInspector)
                }
            }
        }
        .inspector(isPresented: $showsInspector) {
            ContentUnavailableView("No settings yet", systemImage: "slider.horizontal.3")
                .inspectorColumnWidth(min: 220, ideal: 260, max: 400)
        }
    }
}

/// View menu entries, so hidden panes can be brought back without the toolbar.
struct PaneCommands: Commands {
    @AppStorage("showsInspector") private var showsInspector = true
    @AppStorage("showsResults") private var showsResults = false

    var body: some Commands {
        SidebarCommands()
        CommandGroup(after: .sidebar) {
            Toggle("Show Results", isOn: $showsResults)
                .keyboardShortcut("j")
            Toggle("Show Inspector", isOn: $showsInspector)
                .keyboardShortcut("i", modifiers: [.command, .option])
        }
    }
}
