import SwiftUI

/// Stands where the chart goes: proves candles arrive from the backend.
struct ChartPlaceholder: View {
    let backend: Backend
    let symbol: String
    let timeframe: Timeframe

    @State private var message = ""

    private struct Query: Equatable {
        let symbol: String
        let timeframe: Timeframe
        let port: Int?
    }

    private var client: BackendClient? {
        if case .running(let client) = backend.state { client } else { nil }
    }

    var body: some View {
        ContentUnavailableView(
            "No chart yet", systemImage: "chart.xyaxis.line",
            description: Text(client == nil ? backend.state.summary : message)
        )
        .task(id: Query(symbol: symbol, timeframe: timeframe, port: client?.handshake.port)) {
            await load()
        }
    }

    private func load() async {
        guard let client else { return }
        message = "Loading \(symbol)…"
        do {
            let candles = try await client.candles(symbol: symbol, timeframe: timeframe, end: .now)
            message = "\(candles.count) \(timeframe.rawValue) candles"
        } catch {
            // A newer selection cancels this load; its message must not win.
            if !Task.isCancelled { message = error.localizedDescription }
        }
    }
}
