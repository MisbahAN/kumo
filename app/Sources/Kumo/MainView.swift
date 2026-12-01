import SwiftUI

/// Chart over a hideable results panel, watchlist on the right: TradingView's arrangement.
struct MainView: View {
    let backend: Backend

    @AppStorage("symbol") private var symbol = "NVDA"
    @State private var timeframe = Timeframe.d1
    @State private var isSearching = false
    @State private var isChoosingOverlays = false
    @AppStorage("showsInspector") private var showsWatchlist = true
    @AppStorage("showsResults") private var showsResults = false

    var body: some View {
        VSplitView {
            ChartView(backend: backend, symbol: symbol, timeframe: timeframe)
                .frame(maxWidth: .infinity, minHeight: 300, maxHeight: .infinity)
            if showsResults {
                ContentUnavailableView("No backtest results", systemImage: "tablecells")
                    .frame(maxWidth: .infinity, minHeight: 120, idealHeight: 220)
            }
        }
        .toolbar(removing: .title)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                SearchPill { isSearching = true }
                    .keyboardShortcut("k")
                    .help("Search symbols (⌘K)")
            }
            ToolbarSpacer(placement: .navigation)
            ToolbarItem(placement: .navigation) {
                HStack(spacing: 6) {
                    SymbolAvatar(symbol: symbol, size: 20)
                    Text(SymbolCatalog.ticker(symbol)).font(.headline)
                    Text(SymbolCatalog.exchange(symbol))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 6)
            }
            ToolbarItem {
                Picker("Timeframe", selection: $timeframe) {
                    ForEach(Timeframe.allCases) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
            }
            ToolbarItem {
                Button("Overlays", systemImage: "square.3.layers.3d") {
                    isChoosingOverlays = true
                }
                .popover(isPresented: $isChoosingOverlays, arrowEdge: .bottom) {
                    OverlayInspector().frame(width: 320, height: 640)
                }
            }
            ToolbarSpacer()
            ToolbarItem {
                Toggle(
                    "Results", systemImage: "rectangle.bottomthird.inset.filled",
                    isOn: $showsResults)
            }
            ToolbarItem {
                Toggle("Watchlist", systemImage: "sidebar.trailing", isOn: $showsWatchlist)
            }
        }
        .overlay {
            if isSearching {
                ZStack {
                    Color.black.opacity(0.35)
                        .onTapGesture { isSearching = false }
                    SymbolSearch(
                        backend: backend,
                        pick: { picked in
                            symbol = picked
                            isSearching = false
                        },
                        close: { isSearching = false })
                }
            }
        }
        .inspector(isPresented: $showsWatchlist) {
            Watchlist(selection: $symbol)
                .inspectorColumnWidth(min: 180, ideal: 230, max: 340)
        }
    }
}

/// View menu entries, so hidden panes can be brought back without the toolbar.
struct PaneCommands: Commands {
    @AppStorage("showsInspector") private var showsWatchlist = true
    @AppStorage("showsResults") private var showsResults = false

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Toggle("Show Results", isOn: $showsResults)
                .keyboardShortcut("j")
            Toggle("Show Watchlist", isOn: $showsWatchlist)
                .keyboardShortcut("i", modifiers: [.command, .option])
        }
    }
}
