import Charts
import SwiftUI

/// Under the chart: money settings, a Run button, both periods side by side, equity.
struct BacktestPanel: View {
    /// Shared with the chart, so its trades match the results.
    static let skipsNewsKey = "skipsNews"

    let backend: Backend
    let symbol: String

    @AppStorage("backtestBalance") private var balance = 50_000.0
    @AppStorage("backtestRisk") private var riskPercent = 1.0
    @AppStorage("backtestCommission") private var commission = 2.0
    @AppStorage("backtestSlippage") private var slippageTicks = 1.0
    @AppStorage(BacktestPanel.skipsNewsKey) private var skipsNews = true
    @AppStorage(EntryModel.key) private var entry = EntryModel.pullback
    @AppStorage(StrategyRules.key) private var rules = StrategyRules()
    @State private var isEditingRules = false
    @AppStorage(Overlay.key) private var overlays = Overlay.defaults

    @State private var result: Backtest?
    @State private var message = "Set the money rules, then run TJR on this symbol."
    @State private var isRunning = false
    @State private var isExporting = false

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            settings.frame(width: 220)
            if let result {
                metrics(result)
                equity(result)
            } else {
                Text(message)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(12)
        // Results belong to one symbol.
        .onChange(of: symbol) {
            result = nil
            message = "Run again for \(SymbolCatalog.ticker(symbol))."
        }
        .fileExporter(
            isPresented: $isExporting, document: CSVFile(text: result?.csv ?? ""),
            contentType: .commaSeparatedText, defaultFilename: "kumo-\(symbol)-trades"
        ) { outcome in
            if case .failure(let error) = outcome { message = error.localizedDescription }
        }
    }

    private var settings: some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
            field("Balance $", $balance)
            field("Risk %", $riskPercent)
            field("Commission $", $commission)
            field("Slippage ticks", $slippageTicks)
            GridRow {
                Text("Entry")
                Picker("Entry", selection: $entry) {
                    ForEach(EntryModel.allCases) { Text($0.title) }
                }
                .labelsHidden()
                .help("Wait for price to come back to a zone, or enter right after the break")
            }
            Button(rules == StrategyRules() ? "Rules: TJR…" : "Rules: changed…") {
                isEditingRules = true
            }
            .popover(isPresented: $isEditingRules) {
                StrategyEditor().frame(width: 340, height: 400)
            }
            Toggle("Skip news days", isOn: $skipsNews)
                .toggleStyle(.checkbox)
                .help("No trades on CPI, jobs, PPI or Fed decision days")
            GridRow {
                Button(isRunning ? "Running…" : "Run") { Task { await run() } }
                    .keyboardShortcut(.return)
                    .disabled(isRunning)
                Button("Export CSV") { isExporting = true }
                    .disabled(result?.trades.isEmpty ?? true)
            }
        }
    }

    private func field(_ title: String, _ value: Binding<Double>) -> some View {
        GridRow {
            Text(title)
            TextField(title, value: value, format: .number)
                .textFieldStyle(.roundedBorder)
                .labelsHidden()
        }
    }

    private func metrics(_ result: Backtest) -> some View {
        let periods = [result.inSample, result.outOfSample]
        return VStack(alignment: .leading, spacing: 6) {
            Grid(alignment: .trailing, horizontalSpacing: 18, verticalSpacing: 3) {
                GridRow {
                    Text("")
                    Text("In sample").bold()
                    Text("Out of sample").bold()
                }
                row("Trades", periods) { "\($0.trades)" }
                row("Win rate", periods) { $0.winRate.map { Self.percent($0 * 100) } }
                row("Average R", periods) { $0.averageR.map(Self.number) }
                row("Expectancy $", periods) { $0.expectancy.map(Self.number) }
                row("Profit factor", periods) { $0.profitFactor.map(Self.number) }
                row("Net $", periods) { Self.number($0.netPnl) }
                row("Max drawdown", periods) { Self.percent($0.maxDrawdownPct) }
            }
            ForEach(Self.warnings(result, symbol: symbol), id: \.self) { warning in
                Label(warning, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
                    .font(.caption)
            }
        }
        .font(.callout)
        .fixedSize()
    }

    private func row(
        _ title: String, _ periods: [Backtest.Summary],
        _ value: (Backtest.Summary) -> String?
    ) -> some View {
        let values = periods.map { value($0) ?? "–" }
        return GridRow {
            Text(title).foregroundStyle(.secondary).gridColumnAlignment(.leading)
            ForEach(values.indices, id: \.self) { Text(values[$0]) }
        }
    }

    private func equity(_ result: Backtest) -> some View {
        let series = [("In sample", result.inSample), ("Out of sample", result.outOfSample)]
        return Chart {
            RuleMark(y: .value("Start", balance))
                .foregroundStyle(.secondary)
                .lineStyle(StrokeStyle(dash: [4, 4]))
            ForEach(series, id: \.0) { name, summary in
                ForEach(summary.equity, id: \.ts) { point in
                    LineMark(
                        x: .value("Date", Date(timeIntervalSince1970: TimeInterval(point.ts))),
                        y: .value("Balance", point.balance), series: .value("Period", name)
                    )
                    .foregroundStyle(by: .value("Period", name))
                    .symbol(.circle)
                }
            }
        }
        .chartYScale(domain: Self.range(balance, result))
        .frame(minWidth: 160, maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Always includes the starting balance, with some air around the curve.
    static func range(_ start: Double, _ result: Backtest) -> ClosedRange<Double> {
        let values =
            [start] + (result.inSample.equity + result.outOfSample.equity).map(\.balance)
        let low = values.min() ?? start
        let high = values.max() ?? start
        let air = max((high - low) * 0.15, start * 0.005)
        return (low - air)...(high + air)
    }

    static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)))
    }

    static func percent(_ value: Double) -> String {
        number(value) + "%"
    }

    /// Said next to the numbers, so a handful of trades is never mistaken for proof.
    static func warnings(_ result: Backtest, symbol: String) -> [String] {
        var warnings: [String] = []
        let count = result.inSample.trades + result.outOfSample.trades
        if count < 30 {
            warnings.append("Only \(count) \(count == 1 ? "trade" : "trades"): too few to judge.")
        }
        if result.newsUnchecked {
            warnings.append("News calendar ends before this data does.")
        }
        if result.tooSmall > 0 {
            let unit = symbol.hasSuffix("=F") ? "contract" : "share"
            warnings.append("\(result.tooSmall) skipped: one \(unit) risks more than your limit.")
            if let needed = result.balanceNeeded {
                let rounded = (needed / 1_000).rounded(.up) * 1_000
                warnings.append(
                    "A balance of $\(number(rounded)) at this risk % would take them all.")
            }
            if let micro = ["ES=F": "MES1!", "NQ=F": "MNQ1!"][symbol] {
                warnings.append("Or search \(micro): the micro contract risks a tenth.")
            }
        }
        if result.stillOpen > 0 { warnings.append("\(result.stillOpen) still open.") }
        return warnings
    }

    private func run() async {
        guard case .running(let client) = backend.state else {
            message = backend.state.summary
            return
        }
        isRunning = true
        defer { isRunning = false }
        result = nil
        message = "Running…"
        let asked = symbol
        do {
            let found = try await client.backtest(
                symbol: asked, end: .now,
                settings: BacktestSettings(
                    balance: balance, riskPercent: riskPercent, commission: commission,
                    slippageTicks: slippageTicks, skipsNews: skipsNews,
                    entry: entry, rules: rules))
            // The symbol may have changed while waiting.
            guard asked == symbol else { return }
            result = found
            showTradesOnChart()
        } catch {
            message = "Backtest failed: \(error.localizedDescription)"
        }
    }

    private func showTradesOnChart() {
        let names = Overlay.names(in: overlays)
        if !names.contains(Overlay.setups.rawValue) {
            overlays = (names + [Overlay.setups.rawValue]).sorted().joined(separator: ",")
        }
    }
}
