import Foundation
import Testing

@testable import Kumo

struct BackendClientTests {
    @Test func decodesHandshakeLine() throws {
        let line = #"{"port": 51234, "token": "abc-_123"}"#
        let handshake = try JSONDecoder().decode(Handshake.self, from: Data(line.utf8))
        #expect(handshake == Handshake(port: 51234, token: "abc-_123"))
    }

    @Test func requestTargetsLoopbackWithToken() throws {
        let client = BackendClient(handshake: Handshake(port: 51234, token: "secret"))
        let request = try client.request("/health")
        #expect(request.url?.absoluteString == "http://127.0.0.1:51234/health")
        #expect(request.value(forHTTPHeaderField: "X-Kumo-Token") == "secret")
    }
}

struct CandlesTests {
    private let client = BackendClient(handshake: Handshake(port: 51234, token: "secret"))

    @Test func requestEncodesSymbolAndRange() throws {
        let end = Date(timeIntervalSince1970: 1_000_000)
        let request = try client.rangeRequest("/candles", symbol: "ES=F", timeframe: .m1, end: end)
        #expect(
            request.url?.absoluteString
                == "http://127.0.0.1:51234/candles?symbol=ES%3DF&timeframe=1m&start=395200&end=1000000&include_saved=true"
        )
    }

    @Test func decodesBackendCandles() throws {
        let json = #"[{"ts":60,"open":1,"high":2,"low":0.5,"close":1.5,"volume":100}]"#
        let candles = try JSONDecoder().decode([Candle].self, from: Data(json.utf8))
        #expect(candles == [Candle(ts: 60, open: 1, high: 2, low: 0.5, close: 1.5, volume: 100)])
    }
}

struct OverlayRequestTests {
    @Test func gapSizeIsSentAlong() throws {
        let client = BackendClient(handshake: Handshake(port: 1, token: "t"))
        let request = try client.rangeRequest(
            "/overlays", symbol: "NVDA", timeframe: .d1, end: .now,
            extra: [URLQueryItem(name: "gap_candles", value: "2")])
        #expect(request.url?.query()?.hasSuffix("&gap_candles=2") == true)
    }
}
