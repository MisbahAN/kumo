import SwiftUI

nonisolated enum Trend: String, Decodable {
    case up, down

    var title: String { self == .up ? "Bullish" : "Bearish" }
}

/// Which way structure points on each timeframe, and how many agree.
struct TrendTable: View {
    static let key = "showsTrend"
    static let timeframes: [Timeframe] = [.w1, .d1, .h4, .h1, .m15, .m5]

    let client: BackendClient?
    let symbol: String

    private enum Row: Equatable {
        case loading, failed
        case loaded(Trend?)
    }

    @State private var timeframeToRow: [Timeframe: Row] = [:]

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 3) {
            ForEach(Self.timeframes) { timeframe in
                GridRow {
                    Text(timeframe.rawValue).foregroundStyle(.secondary)
                    cell(timeframeToRow[timeframe] ?? .loading)
                }
            }
            Divider()
            Text(Self.summary(trends)).fontWeight(.semibold)
        }
        .font(.caption)
        .fixedSize()
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.black, lineWidth: 0.5))
        .task(id: "\(symbol) \(client?.handshake.port ?? 0)") { await load() }
    }

    @ViewBuilder
    private func cell(_ row: Row) -> some View {
        switch row {
        case .loading: Text("…")
        case .failed: Text("Failed")
        case .loaded(nil): Text("No break yet")
        case .loaded(let trend?):
            Text("\(trend == .up ? "▲" : "▼") \(trend.title)")
                .foregroundStyle(trend == .up ? Color.blue : Color.primary)
        }
    }

    private var trends: [Trend?] {
        Self.timeframes.map { timeframe in
            if case .loaded(let trend) = timeframeToRow[timeframe] { trend } else { nil }
        }
    }

    /// Counts against every row, so one still loading never looks like agreement.
    static func summary(_ trends: [Trend?]) -> String {
        let up = trends.count { $0 == .up }
        let down = trends.count { $0 == .down }
        if up == down { return "Mixed" }
        return "\(max(up, down)) of \(trends.count) \(up > down ? "bullish" : "bearish")"
    }

    private func load() async {
        timeframeToRow = [:]
        guard let client else { return }
        // One at a time: the backend serves requests in turn anyway.
        for timeframe in Self.timeframes {
            let row: Row
            do {
                row = .loaded(
                    try await client.trend(symbol: symbol, timeframe: timeframe, end: .now))
            } catch {
                row = .failed
            }
            if Task.isCancelled { return }
            timeframeToRow[timeframe] = row
        }
    }
}
