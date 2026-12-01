import Testing

@testable import Kumo

@MainActor
struct StrategyRulesTests {
    @Test func survivesStorage() {
        var rules = StrategyRules()
        rules.windowEnd = 690
        rules.minRewardToRisk = 2.5
        rules.fractalSwings = true
        #expect(StrategyRules(rawValue: rules.rawValue) == rules)
        #expect(StrategyRules(rawValue: "1,2") == nil)
    }

    @Test func defaultsAreSentAsTJRs() {
        let pairs = StrategyRules().query.map { "\($0.name)=\($0.value ?? "")" }
        #expect(
            pairs == [
                "window_end=11:00", "stop_buffer_ticks=2", "min_reward_to_risk=1.0",
                "max_trades_per_day=1", "order_block_zone=leg", "swing_rule=two_candle",
            ])
    }
}
