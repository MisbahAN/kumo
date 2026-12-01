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
}
