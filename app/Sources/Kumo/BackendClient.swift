import Foundation

/// The first line `kumo serve` prints.
nonisolated struct Handshake: Decodable, Equatable {
    let port: Int
    let token: String
}

nonisolated struct SymbolMatch: Decodable, Equatable, Identifiable {
    let symbol: String
    let name: String
    let exchange: String
    let kind: String

    var id: String { symbol }
}

nonisolated struct BackendClient {
    let handshake: Handshake

    func request(_ path: String, query: [URLQueryItem] = []) throws -> URLRequest {
        var components = URLComponents()
        components.scheme = "http"
        components.host = "127.0.0.1"
        components.port = handshake.port
        components.path = path
        if !query.isEmpty { components.queryItems = query }
        guard let url = components.url else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.setValue(handshake.token, forHTTPHeaderField: "X-Kumo-Token")
        return request
    }

    /// `/candles` and `/overlays` take the same range, so their bar times line up.
    func rangeRequest(
        _ path: String, symbol: String, timeframe: Timeframe, end: Date,
        extra: [URLQueryItem] = []
    ) throws -> URLRequest {
        let start = end.addingTimeInterval(-timeframe.lookback)
        var request = try request(
            path,
            query: [
                URLQueryItem(name: "symbol", value: symbol),
                URLQueryItem(name: "timeframe", value: timeframe.rawValue),
                URLQueryItem(name: "start", value: String(Int(start.timeIntervalSince1970))),
                URLQueryItem(name: "end", value: String(Int(end.timeIntervalSince1970))),
                // Bars saved on earlier days, beyond what Yahoo still serves.
                URLQueryItem(name: "include_saved", value: "true"),
            ] + extra)
        // The first fetch of a symbol downloads its whole history.
        request.timeoutInterval = 180
        return request
    }

    func candles(symbol: String, timeframe: Timeframe, end: Date) async throws -> [Candle] {
        let data = try await fetch("/candles", symbol: symbol, timeframe: timeframe, end: end)
        return try JSONDecoder().decode([Candle].self, from: data)
    }

    /// Raw JSON: the chart page reads it directly.
    func overlays(
        symbol: String, timeframe: Timeframe, end: Date, gapCandles: Int
    ) async throws -> String {
        let data = try await fetch(
            "/overlays", symbol: symbol, timeframe: timeframe, end: end,
            extra: [URLQueryItem(name: "gap_candles", value: String(gapCandles))])
        return String(decoding: data, as: UTF8.self)
    }

    private func fetch(
        _ path: String, symbol: String, timeframe: Timeframe, end: Date,
        extra: [URLQueryItem] = []
    ) async throws -> Data {
        try await send(
            rangeRequest(
                path, symbol: symbol, timeframe: timeframe, end: end, extra: extra))
    }

    /// "up", "down", or nil before the first break of structure.
    func trend(symbol: String, timeframe: Timeframe, end: Date) async throws -> Trend? {
        struct Response: Decodable { let direction: Trend? }
        let data = try await fetch("/trend", symbol: symbol, timeframe: timeframe, end: end)
        return try JSONDecoder().decode(Response.self, from: data).direction
    }

    /// Raw JSON, like overlays. The first call downloads 5m, 15m and daily history.
    func setups(
        symbol: String, end: Date, skipsNews: Bool, entry: EntryModel, rules: StrategyRules
    ) async throws -> String {
        var request = try request(
            "/setups",
            query: [
                URLQueryItem(name: "symbol", value: symbol),
                URLQueryItem(name: "end", value: String(Int(end.timeIntervalSince1970))),
                URLQueryItem(name: "skip_news", value: "\(skipsNews)"),
                URLQueryItem(name: "entry_model", value: entry.rawValue),
            ] + rules.query)
        request.timeoutInterval = 180
        return String(decoding: try await send(request), as: UTF8.self)
    }

    func backtest(
        symbol: String, end: Date, settings: BacktestSettings
    ) async throws -> Backtest {
        var request = try request(
            "/backtest",
            query: [
                URLQueryItem(name: "symbol", value: symbol),
                URLQueryItem(name: "end", value: String(Int(end.timeIntervalSince1970))),
            ] + settings.query)
        request.timeoutInterval = 180
        return try Backtest.decode(try await send(request))
    }

    /// GDELT can take a minute: the backend retries when it refuses.
    func sentiment(symbol: String, name: String) async throws -> Sentiment {
        var request = try request(
            "/sentiment",
            query: [
                URLQueryItem(name: "symbol", value: symbol),
                URLQueryItem(name: "name", value: name),
            ])
        request.timeoutInterval = 300
        return try Sentiment.decode(try await send(request))
    }

    func search(_ query: String) async throws -> [SymbolMatch] {
        let request = try request("/search", query: [URLQueryItem(name: "query", value: query)])
        return try JSONDecoder().decode([SymbolMatch].self, from: try await send(request))
    }

    private func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw BackendError(status: (response as? HTTPURLResponse)?.statusCode ?? 0, body: data)
        }
        return data
    }

    func checkHealth() async throws {
        let (_, response) = try await URLSession.shared.data(for: request("/health"))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
    }
}
