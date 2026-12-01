import SwiftUI

/// Chart over a hideable results panel, watchlist on the right: TradingView's arrangement.
struct MainView: View {
    let backend: Backend

    @AppStorage("symbol") private var symbol = "NVDA"
    @AppStorage(Timeframe.key) private var timeframe = Timeframe.d1
    @AppStorage("showsSplit") private var showsSplit = false
    @AppStorage("secondTimeframe") private var secondTimeframe = Timeframe.m5
    @State private var isSearching = false
    @State private var isChoosingOverlays = false
    @AppStorage("showsInspector") private var showsWatchlist = true
    @AppStorage("showsResults") private var showsResults = false

    var body: some View {
        VSplitView {
            HSplitView {
                ChartView(backend: backend, symbol: symbol, timeframe: timeframe)
                    .frame(minWidth: 360, maxWidth: .infinity, maxHeight: .infinity)
                if showsSplit {
                    secondChart
                }
            }
            .frame(minHeight: 300, maxHeight: .infinity)
            if showsResults {
                ResultsPanel(backend: backend, symbol: symbol)
                    .frame(maxWidth: .infinity, minHeight: 280, idealHeight: 290)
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
                Toggle("Two Charts", systemImage: "rectangle.split.2x1", isOn: $showsSplit)
                    .help("A second chart with its own timeframe")
            }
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

    private var secondChart: some View {
        VStack(spacing: 0) {
            Picker("Second timeframe", selection: $secondTimeframe) {
                ForEach(Timeframe.allCases) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(6)
            ChartView(
                backend: backend, symbol: symbol, timeframe: secondTimeframe, isSecondary: true)
        }
        .frame(minWidth: 320, maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// View menu entries, so hidden panes can be brought back without the toolbar.
struct PaneCommands: Commands {
    @AppStorage("showsInspector") private var showsWatchlist = true
    @AppStorage("showsResults") private var showsResults = false
    @AppStorage("showsSplit") private var showsSplit = false

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Toggle("Show Results", isOn: $showsResults)
                .keyboardShortcut("j")
            Toggle("Two Charts", isOn: $showsSplit)
                .keyboardShortcut("d")
            Toggle("Show Watchlist", isOn: $showsWatchlist)
                .keyboardShortcut("i", modifiers: [.command, .option])
        }
    }
}
