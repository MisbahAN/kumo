import SwiftUI
import WebKit

/// Candles for the selected symbol and timeframe, drawn in a web view.
struct ChartView: View {
    let backend: Backend
    let symbol: String
    let timeframe: Timeframe

    @AppStorage(CandleStyle.key) private var candleStyle = CandleStyle.blueBlack
    @State private var isEditingCandles = false
    @AppStorage(Overlay.key) private var enabledOverlays = Overlay.defaults
    @AppStorage(OverlayColors.key) private var overlayColors = OverlayColors()
    @AppStorage(Overlay.gapCandlesKey) private var gapCandles = 2
    @AppStorage(BacktestPanel.skipsNewsKey) private var skipsNews = true
    @AppStorage(EntryModel.key) private var entryModel = EntryModel.pullback
    @AppStorage(StrategyRules.key) private var rules = StrategyRules()
    @AppStorage(Overlay.newsKey) private var showsNews = true
    @AppStorage(OverlayRange.key) private var range = OverlayRange.halfYear
    @AppStorage(OverlayRange.countKey) private var rangeCount = 5
    @AppStorage(OverlayRange.unitKey) private var rangeUnit = OverlayRange.Unit.days
    /// Time of the newest bar on screen, which relative ranges count back from.
    @State private var latestBar = Date.now
    @State private var isReloading = false
    /// Bumped by "Try Again".
    @State private var attempt = 0
    @AppStorage(AppPaths.repoKey) private var repoPath = AppPaths.defaultRepo
    /// What is on screen, so overlay settings can refresh without touching the candles.
    @State private var drawn: (symbol: String, timeframe: Timeframe, end: Date)?
    @AppStorage(OverlayRange.fromKey) private var rangeFrom = Date.now.timeIntervalSince1970
    @AppStorage(OverlayRange.toKey) private var rangeTo = Date.now.timeIntervalSince1970
    @AppStorage(TrendTable.key) private var showsTrend = true
    @State private var store: DrawingStore
    @State private var page: WebPage
    @State private var isPageReady = false
    /// Shown over the chart; nil once candles are drawn.
    @State private var message: String? = ""

    /// The chart beside the main one: no tools, drawings shown but not edited.
    private let isSecondary: Bool

    init(backend: Backend, symbol: String, timeframe: Timeframe, isSecondary: Bool = false) {
        self.isSecondary = isSecondary
        self.backend = backend
        self.symbol = symbol
        self.timeframe = timeframe
        let store = DrawingStore(isReadOnly: isSecondary)
        let configuration = WebPage.Configuration()
        configuration.userContentController.add(store, name: "drawings")
        _store = State(initialValue: store)
        _page = State(initialValue: WebPage(configuration: configuration))
    }

    private struct Query: Equatable {
        let symbol: String
        let timeframe: Timeframe
        let port: Int?
        let isPageReady: Bool
        let attempt: Int
    }

    private var client: BackendClient? {
        if case .running(let client) = backend.state { client } else { nil }
    }

    var body: some View {
        HStack(spacing: 0) {
            if !isSecondary {
                DrawingRail(
                    armedTool: store.armedTool,
                    arm: { kind in run("drawings.setTool(kind)", ["kind": kind ?? NSNull()]) },
                    isRevealing: store.isRevealing,
                    toggleReveal: { run(store.isRevealing ? "clearReveal()" : "startReveal()") },
                    removeAll: { run("drawings.clear()") })
                Divider()
            }
            chart
        }
    }

    private var chart: some View {
        WebView(page)
            // Swipes and pinches belong to the chart, not to the web view.
            .webViewBackForwardNavigationGestures(.disabled)
            .webViewMagnificationGestures(.disabled)
            .toolbar {
                if !isSecondary {
                    ToolbarItem {
                        Button("Candle Colors", systemImage: "paintpalette") {
                            isEditingCandles = true
                        }
                        .popover(isPresented: $isEditingCandles) {
                            CandleStyleEditor().frame(width: 340, height: 220)
                        }
                    }
                }
            }
            .overlay(alignment: .top) {
                if isReloading {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text("Loading \(timeframe.rawValue)…").font(.caption)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.regularMaterial, in: .capsule)
                    .padding(.top, 8)
                }
            }
            .overlay {
                if let message {
                    ContentUnavailableView {
                        Label("No chart yet", systemImage: "chart.xyaxis.line")
                    } description: {
                        Text(client == nil ? backend.state.summary : message)
                    } actions: {
                        retryButton(message)
                    }
                    .background(.background)
                }
            }
            .overlay(alignment: .topTrailing) {
                if showsTrend, !isSecondary, message == nil {
                    TrendTable(client: client, symbol: symbol)
                        // Clear of the price axis.
                        .padding(.top, 8)
                        .padding(.trailing, 72)
                }
            }
            .task { await loadPage() }
            .onReceive(NotificationCenter.default.publisher(for: DrawingStore.saved)) { note in
                guard isSecondary, note.object as? String == symbol, message == nil else { return }
                run(
                    "loadDrawings(symbol, json)",
                    ["symbol": symbol, "json": store.json(for: symbol)])
            }
            .task(
                id: Query(
                    symbol: symbol, timeframe: timeframe, port: client?.handshake.port,
                    isPageReady: isPageReady, attempt: attempt)
            ) {
                await loadCandles()
            }
            .onChange(of: candleStyle) { Task { await applyColors() } }
            .onChange(of: enabledOverlays) { Task { await applyOverlayChoice() } }
            .onChange(of: choice) { applyRange() }
            .onChange(of: overlayColors) { applyOverlayColors() }
            .onChange(of: showsNews) { run("setNewsShown(shown)", ["shown": showsNews]) }
            .onChange(of: gapCandles) { Task { await refreshOverlays() } }
            .onChange(of: skipsNews) { Task { await refreshOverlays() } }
            .onChange(of: entryModel) { Task { await refreshOverlays() } }
            .onChange(of: rules) { Task { await refreshOverlays() } }
    }

    @ViewBuilder
    private func retryButton(_ message: String) -> some View {
        if case .failed = backend.state {
            Button("Restart Backend") {
                Task {
                    await backend.start(repo: URL(filePath: repoPath), database: AppPaths.database)
                }
            }
        } else if client != nil, !message.isEmpty, !message.hasPrefix("Loading") {
            Button("Try Again") { attempt += 1 }
        }
    }

    private func loadPage() async {
        do {
            for try await _ in page.load(html: try ChartPage.html()) {}
            await applyColors()
            await applyOverlayChoice()
            applyRange()
            applyOverlayColors()
            run("setNewsShown(shown)", ["shown": showsNews])
            if isSecondary { run("drawings.setInteractive(false)") }
            isPageReady = true
        } catch {
            message = BackendError.describe(error)
        }
    }

    private func applyColors() async {
        do {
            _ = try await page.callJavaScript(
                "setColors(colors)", arguments: ["colors": candleStyle.colors])
        } catch {
            message = BackendError.describe(error)
        }
    }

    private func applyOverlayChoice() async {
        do {
            _ = try await page.callJavaScript(
                "setEnabled(names)", arguments: ["names": Overlay.names(in: enabledOverlays)])
        } catch {
            message = BackendError.describe(error)
        }
    }

    private var choice: OverlayRange.Choice {
        OverlayRange.Choice(
            range: range, count: rangeCount, unit: rangeUnit,
            from: Date(timeIntervalSince1970: rangeFrom),
            to: Date(timeIntervalSince1970: rangeTo))
    }

    private func applyRange() {
        let bounds = OverlayRange.bounds(choice, latest: latestBar)
        run(
            "setRange(from, to)",
            ["from": bounds.from ?? NSNull(), "to": bounds.to ?? NSNull()])
    }

    private func applyOverlayColors() {
        run("setOverlayColors(colors)", ["colors": overlayColors.nameToHex])
    }

    private func run(_ script: String, _ arguments: [String: Any] = [:]) {
        Task {
            do {
                _ = try await page.callJavaScript(script, arguments: arguments)
            } catch {
                message = BackendError.describe(error)
            }
        }
    }

    /// Overlays and trades for the candles on screen. Drawn after them, which should not
    /// wait for the detectors.
    private func refreshOverlays() async {
        guard let client, let drawn else { return }
        do {
            let overlays = try await client.overlays(
                symbol: drawn.symbol, timeframe: drawn.timeframe, end: drawn.end,
                gapCandles: gapCandles)
            guard self.drawn?.end == drawn.end else { return }
            _ = try await page.callJavaScript("setOverlays(json)", arguments: ["json": overlays])
            // Last, since it needs three timeframes of history.
            let setups = try await client.setups(
                symbol: drawn.symbol, end: drawn.end, skipsNews: skipsNews, entry: entryModel,
                rules: rules)
            guard self.drawn?.end == drawn.end else { return }
            _ = try await page.callJavaScript("setSetups(json)", arguments: ["json": setups])
        } catch {
            if !Task.isCancelled { message = BackendError.describe(error) }
        }
    }

    private func loadCandles() async {
        guard let client, isPageReady else { return }
        // Same symbol: the old candles stay on screen while the new ones load.
        isReloading = drawn?.symbol == symbol
        message = isReloading ? nil : "Loading \(symbol)…"
        defer { if !Task.isCancelled { isReloading = false } }
        do {
            let end = Date.now
            let candles = try await client.candles(symbol: symbol, timeframe: timeframe, end: end)
            // A newer selection cancels this load; its bars must not win.
            try Task.checkCancellation()
            guard !candles.isEmpty else {
                message = "No \(timeframe.rawValue) candles for \(symbol)."
                return
            }
            let json = String(decoding: try JSONEncoder().encode(candles), as: UTF8.self)
            // Same symbol: stay on the dates being looked at.
            _ = try await page.callJavaScript(
                "show(candles, intraday, keepPlace, extendedHours, timeframe)",
                arguments: [
                    "candles": json, "intraday": timeframe.isIntraday,
                    "timeframe": timeframe.rawValue,
                    "keepPlace": drawn?.symbol == symbol,
                    "extendedHours": SymbolCatalog.hasExtendedHours(symbol),
                ])
            drawn = (symbol, timeframe, end)
            if let last = candles.last {
                latestBar = Date(timeIntervalSince1970: TimeInterval(last.ts))
                applyRange()
            }
            // After the candles: drawings are anchored to bar times.
            _ = try await page.callJavaScript(
                "loadDrawings(symbol, json)",
                arguments: ["symbol": symbol, "json": store.json(for: symbol)])
            message = nil
            isReloading = false
            await refreshOverlays()
        } catch {
            if !Task.isCancelled { message = BackendError.describe(error) }
        }
    }
}
