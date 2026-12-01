import Foundation

/// The first line `kumo serve` prints.
nonisolated struct Handshake: Decodable, Equatable {
    let port: Int
    let token: String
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

    func candlesRequest(symbol: String, timeframe: Timeframe, end: Date) throws -> URLRequest {
        let start = end.addingTimeInterval(-timeframe.lookback)
        var request = try request(
            "/candles",
            query: [
                URLQueryItem(name: "symbol", value: symbol),
                URLQueryItem(name: "timeframe", value: timeframe.rawValue),
                URLQueryItem(name: "start", value: String(Int(start.timeIntervalSince1970))),
                URLQueryItem(name: "end", value: String(Int(end.timeIntervalSince1970))),
            ])
        // The first fetch of a symbol downloads its whole history.
        request.timeoutInterval = 180
        return request
    }

    func candles(symbol: String, timeframe: Timeframe, end: Date) async throws -> [Candle] {
        let request = try candlesRequest(symbol: symbol, timeframe: timeframe, end: end)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode([Candle].self, from: data)
    }

    func checkHealth() async throws {
        let (_, response) = try await URLSession.shared.data(for: request("/health"))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
    }
}
