import Charts
import SwiftUI

/// News tone and article count for the current ticker, with price beside it.
struct SentimentPanel: View {
    let backend: Backend
    let symbol: String

    @AppStorage(SentimentRange.key) private var range = SentimentRange.week
    @AppStorage(SentimentRange.fromKey) private var from =
        Date.now.timeIntervalSince1970 - 14 * 86_400
    @AppStorage(SentimentRange.toKey) private var to = Date.now.timeIntervalSince1970

    @State private var sentiment: Sentiment?
    @State private var closes: [Candle] = []
    @State private var message = "Asking GDELT for news… this can take a minute."

    private var days: [Sentiment.Day] {
        range.days(
            sentiment?.days ?? [], from: Date(timeIntervalSince1970: from),
            to: Date(timeIntervalSince1970: to))
    }

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            controls.frame(width: 220)
            if sentiment != nil, !days.isEmpty {
                charts
            } else {
                Text(sentiment == nil ? message : "No news in this range.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(12)
        .task(id: "\(symbol) \(backend.state.summary)") { await load() }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Range", selection: $range) {
                ForEach(SentimentRange.allCases) { Text($0.title) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            if range == .custom {
                DatePicker("From", selection: date($from), displayedComponents: .date)
                DatePicker("To", selection: date($to), displayedComponents: .date)
            }
            if let summary = SentimentSummary(days) {
                Text(summary.label).font(.title2.weight(.semibold))
                Text("Average tone \(BacktestPanel.number(summary.tone))")
                Text("\(summary.articles) articles")
            }
            if sentiment?.stale == true {
                Label("GDELT is busy: older data", systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            Spacer()
            if let term = sentiment?.term {
                Text("Searched for “\(term)”").font(.caption).foregroundStyle(.secondary)
            }
            if let url = URL(string: "https://www.gdeltproject.org") {
                Link("News data: GDELT Project", destination: url)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var charts: some View {
        let window = days.first!.date...days.last!.date.addingTimeInterval(86_400)
        return VStack(spacing: 4) {
            Chart(days, id: \.ts) { day in
                BarMark(
                    x: .value("Day", day.date, unit: .day), y: .value("Tone", day.tone)
                )
                .foregroundStyle(day.tone >= 0 ? Color.green : Color.red)
                .annotation(position: .top) {
                    if days.count <= 14 {
                        Text("\(day.articles)").font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
            .chartXScale(domain: window)
            .chartYAxisLabel("Tone (numbers: articles)")
            Chart(
                closes.filter { window.contains(Date(timeIntervalSince1970: TimeInterval($0.ts))) },
                id: \.ts
            ) {
                LineMark(
                    x: .value("Day", Date(timeIntervalSince1970: TimeInterval($0.ts))),
                    y: .value("Close", $0.close))
            }
            .chartXScale(domain: window)
            .chartYScale(domain: .automatic(includesZero: false))
            .chartYAxisLabel("Price")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func date(_ seconds: Binding<Double>) -> Binding<Date> {
        Binding {
            Date(timeIntervalSince1970: seconds.wrappedValue)
        } set: {
            seconds.wrappedValue = $0.timeIntervalSince1970
        }
    }

    private func load() async {
        guard case .running(let client) = backend.state else {
            message = backend.state.summary
            return
        }
        sentiment = nil
        message = "Asking GDELT for news… this can take a minute."
        let asked = symbol
        do {
            let found = try await client.sentiment(
                symbol: asked, name: SymbolCatalog.name(asked))
            let candles = try await client.candles(symbol: asked, timeframe: .d1, end: .now)
            guard asked == symbol else { return }
            closes = candles
            sentiment = found
        } catch {
            if !Task.isCancelled {
                message = "No news sentiment right now: \(error.localizedDescription)"
            }
        }
    }
}

/// Backtest or sentiment, one panel under the chart.
struct ResultsPanel: View {
    let backend: Backend
    let symbol: String

    @AppStorage("resultsTab") private var tab = Tab.backtest

    enum Tab: String, CaseIterable, Identifiable {
        case backtest = "Backtest"
        case sentiment = "Sentiment"

        var id: Self { self }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Panel", selection: $tab) {
                ForEach(Tab.allCases) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 220)
            .padding(.top, 8)
            switch tab {
            case .backtest: BacktestPanel(backend: backend, symbol: symbol)
            case .sentiment: SentimentPanel(backend: backend, symbol: symbol)
            }
        }
    }
}
