import SwiftUI
import WebKit

/// Candles for the selected symbol and timeframe, drawn in a web view.
struct ChartView: View {
    let backend: Backend
    let symbol: String
    let timeframe: Timeframe

    @AppStorage(CandleColors.key) private var colors = CandleColors.greenRed
    @State private var page = WebPage()
    @State private var isPageReady = false
    /// Shown over the chart; nil once candles are drawn.
    @State private var message: String? = ""

    private struct Query: Equatable {
        let symbol: String
        let timeframe: Timeframe
        let port: Int?
        let isPageReady: Bool
    }

    private var client: BackendClient? {
        if case .running(let client) = backend.state { client } else { nil }
    }

    var body: some View {
        WebView(page)
            .overlay {
                if let message {
                    ContentUnavailableView(
                        "No chart yet", systemImage: "chart.xyaxis.line",
                        description: Text(client == nil ? backend.state.summary : message)
                    )
                    .background(.background)
                }
            }
            .task { await loadPage() }
            .task(
                id: Query(
                    symbol: symbol, timeframe: timeframe, port: client?.handshake.port,
                    isPageReady: isPageReady)
            ) {
                await loadCandles()
            }
            .onChange(of: colors) { Task { await applyColors() } }
    }

    private func loadPage() async {
        do {
            for try await _ in page.load(html: try ChartPage.html()) {}
            await applyColors()
            isPageReady = true
        } catch {
            message = error.localizedDescription
        }
    }

    private func applyColors() async {
        do {
            _ = try await page.callJavaScript(
                "setColors(up, down)", arguments: ["up": colors.up, "down": colors.down])
        } catch {
            message = error.localizedDescription
        }
    }

    private func loadCandles() async {
        guard let client, isPageReady else { return }
        message = "Loading \(symbol)…"
        do {
            let candles = try await client.candles(symbol: symbol, timeframe: timeframe, end: .now)
            // A newer selection cancels this load; its bars must not win.
            try Task.checkCancellation()
            guard !candles.isEmpty else {
                message = "No \(timeframe.rawValue) candles for \(symbol)."
                return
            }
            let json = String(decoding: try JSONEncoder().encode(candles), as: UTF8.self)
            _ = try await page.callJavaScript(
                "show(candles, intraday)",
                arguments: ["candles": json, "intraday": timeframe.isIntraday])
            message = nil
        } catch {
            if !Task.isCancelled { message = error.localizedDescription }
        }
    }
}
