import Testing

@testable import Kumo

@MainActor
struct TrendTests {
    @Test func summaryCountsAgainstEveryTimeframe() {
        #expect(TrendTable.summary([.up, .up, .down, nil]) == "2 of 4 bullish")
        #expect(TrendTable.summary([.down, .down, .down]) == "3 of 3 bearish")
        #expect(TrendTable.summary([.up, .down]) == "Mixed")
    }
}
