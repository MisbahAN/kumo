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
}
