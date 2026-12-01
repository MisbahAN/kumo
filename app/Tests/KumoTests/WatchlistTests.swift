import Foundation
import Testing

@testable import Kumo

@MainActor
struct WatchlistTests {
    @Test func addsOnceAndRemoves() {
        var list = SavedSymbols(stored: "NVDA,ES=F")
        list.add("AAPL")
        list.add("NVDA")
        #expect(list.symbols == ["NVDA", "ES=F", "AAPL"])
        list.remove("ES=F")
        #expect(list.stored == "NVDA,AAPL")
    }

    @Test func decodesSearchResults() throws {
        let json = #"[{"symbol":"AAPL","name":"Apple Inc.","exchange":"NASDAQ","kind":"Equity"}]"#
        let matches = try JSONDecoder().decode([SymbolMatch].self, from: Data(json.utf8))
        #expect(matches.first?.symbol == "AAPL")
    }
}
