import Foundation
import Testing

@testable import Kumo

@MainActor
struct SymbolSearchTests {
    @Test(
        arguments: zip(
            [SymbolFilter.stocks, .funds, .funds, .futures, .forex, .crypto, .indices],
            ["Equity", "ETF", "Fund", "Futures", "Currency", "Cryptocurrency", "Index"]))
    func filterKeepsItsYahooType(filter: SymbolFilter, kind: String) {
        #expect(filter.keeps(kind))
        #expect(SymbolFilter.all.keeps(kind))
    }

    @Test func avatarColorIsStable() {
        #expect(SymbolAvatar.color(for: "NVDA") == SymbolAvatar.color(for: "NVDA"))
    }

    @Test(
        arguments: zip(
            ["ES=F", "EURUSD=X", "^GSPC", "BTC-USD", "BRK-B"],
            ["ES1!", "EURUSD", "GSPC", "BTCUSD", "BRK-B"]))
    func tickerHidesYahooSuffixes(symbol: String, shown: String) {
        #expect(SymbolCatalog.ticker(symbol) == shown)
    }

    @Test func searchedNamesAreRemembered() throws {
        let suite = "kumo-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(SymbolCatalog.name("ZZZ", defaults: defaults).isEmpty)
        SymbolCatalog.remember(
            SymbolMatch(symbol: "ZZZ", name: "Zed Corp", exchange: "", kind: ""),
            defaults: defaults)
        #expect(SymbolCatalog.name("ZZZ", defaults: defaults) == "Zed Corp")
    }

    @Test(
        arguments: zip(
            ["NVDA", "BTC-USD", "EURUSD=X", "JPY=X", "GC=F"],
            [
                "symbol/NVDA", "crypto/BTC", "currency-pair/EUR/USD", "currency-pair/USD/JPY",
                "commodity/gold",
            ]))
    func logoPathMatchesTheKindOfSymbol(symbol: String, path: String) {
        #expect(SymbolLogo.of(symbol) == .image(path: path))
    }

    @Test func indexFuturesGetDrawnBadges() {
        #expect(SymbolLogo.of("ES=F") == .badge(text: "500", hex: "#131722"))
        #expect(SymbolLogo.of("MUN=F").url == nil)
    }

    @Test(
        arguments: zip(
            ["NVDA", "BRK-B", "ES=F", "^GSPC", "BTC-USD", "EURUSD=X", "ASML.AS"],
            [true, true, false, false, false, false, false]))
    func onlyUSStocksHaveExtendedHours(symbol: String, expected: Bool) {
        #expect(SymbolCatalog.hasExtendedHours(symbol) == expected)
    }
}
