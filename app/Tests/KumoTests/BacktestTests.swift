import Foundation
import Testing

@testable import Kumo

@MainActor
struct BacktestTests {
    private let json = """
        {"first_ts":0,"last_ts":100,"split_ts":70,"too_small":1,"balance_needed":51250,"still_open":0,"news_unchecked":true,
        "in_sample":{"trades":1,"win_rate":1,"average_r":2,"expectancy":50,"profit_factor":null,
        "net_pnl":50,"max_drawdown_pct":0,"equity":[{"ts":10,"balance":1050}]},
        "out_of_sample":{"trades":0,"win_rate":null,"average_r":null,"expectancy":null,
        "profit_factor":null,"net_pnl":0,"max_drawdown_pct":0,"equity":[]},
        "trades":[{"direction":"down","entry_ts":0,"exit_ts":60,"entry":10,"exit":9,"stop":10.5,
        "target":9,"size":50,"pnl":46,"r":1.84,"out_of_sample":false}]}
        """

    @Test func decodesAndWritesCSV() throws {
        let result = try Backtest.decode(Data(json.utf8))
        #expect(result.inSample.winRate == 1)
        #expect(
            result.csv.split(separator: "\n").last
                == "short,1970-01-01T00:00:00Z,1970-01-01T00:01:00Z,10.0,9.0,10.5,9.0,50,46.00,1.84,in"
        )
    }

    @Test func equityAxisIncludesTheStartingBalance() throws {
        let range = BacktestPanel.range(1_000, try Backtest.decode(Data(json.utf8)))
        #expect(range.contains(1_000))
        #expect(range.contains(1_050))
    }

    @Test func fewTradesAreFlagged() throws {
        let warnings = BacktestPanel.warnings(
            try Backtest.decode(Data(json.utf8)), symbol: "ES=F")
        #expect(warnings.first == "Only 1 trade: too few to judge.")
        #expect(warnings.contains("News calendar ends before this data does."))
        #expect(warnings.contains("1 skipped: one contract risks more than your limit."))
        #expect(warnings.contains { $0.contains("52,000") })
        #expect(warnings.last?.contains("MES1!") == true)
    }
}
