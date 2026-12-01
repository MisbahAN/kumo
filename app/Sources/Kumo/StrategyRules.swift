import SwiftUI

/// TJR's adjustable parameters. The defaults are the ones in `docs/STRATEGY_TJR.md`.
nonisolated struct StrategyRules: Equatable, RawRepresentable {
    static let key = "strategyRules"

    /// Minutes after midnight, New York.
    var windowEnd = 11 * 60
    var stopBufferTicks = 2
    var minRewardToRisk = 1.0
    var maxTradesPerDay = 1
    var wickBlocks = false
    var fractalSwings = false

    init() {}

    init?(rawValue: String) {
        let parts = rawValue.split(separator: ",").map(String.init)
        guard parts.count == 6, let end = Int(parts[0]), let buffer = Int(parts[1]),
            let reward = Double(parts[2]), let trades = Int(parts[3])
        else { return nil }
        windowEnd = end
        stopBufferTicks = buffer
        minRewardToRisk = reward
        maxTradesPerDay = trades
        wickBlocks = parts[4] == "true"
        fractalSwings = parts[5] == "true"
    }

    var rawValue: String {
        "\(windowEnd),\(stopBufferTicks),\(minRewardToRisk),\(maxTradesPerDay),"
            + "\(wickBlocks),\(fractalSwings)"
    }

    var windowEndText: String {
        String(format: "%02d:%02d", windowEnd / 60, windowEnd % 60)
    }

    var query: [URLQueryItem] {
        [
            URLQueryItem(name: "window_end", value: windowEndText),
            URLQueryItem(name: "stop_buffer_ticks", value: "\(stopBufferTicks)"),
            URLQueryItem(name: "min_reward_to_risk", value: "\(minRewardToRisk)"),
            URLQueryItem(name: "max_trades_per_day", value: "\(maxTradesPerDay)"),
            URLQueryItem(name: "order_block_zone", value: wickBlocks ? "wick_to_body" : "leg"),
            URLQueryItem(name: "swing_rule", value: fractalSwings ? "fractal" : "two_candle"),
        ]
    }
}

struct StrategyEditor: View {
    @AppStorage(StrategyRules.key) private var rules = StrategyRules()

    var body: some View {
        Form {
            Section("TJR rules") {
                Stepper(value: $rules.windowEnd, in: (10 * 60)...(16 * 60), step: 30) {
                    LabeledContent("Enter until", value: "\(rules.windowEndText) New York")
                }
                Stepper(value: $rules.stopBufferTicks, in: 0...20) {
                    LabeledContent("Stop beyond sweep", value: "\(rules.stopBufferTicks) ticks")
                }
                Stepper(value: $rules.minRewardToRisk, in: 0.5...5, step: 0.5) {
                    LabeledContent(
                        "Minimum target", value: "\(BacktestPanel.number(rules.minRewardToRisk))R")
                }
                Stepper(value: $rules.maxTradesPerDay, in: 1...5) {
                    LabeledContent("Trades per day", value: "\(rules.maxTradesPerDay)")
                }
                Picker("Order block", selection: $rules.wickBlocks) {
                    Text("Whole leg").tag(false)
                    Text("Wick to body").tag(true)
                }
                Picker("Swings", selection: $rules.fractalSwings) {
                    Text("Two candles").tag(false)
                    Text("Five-bar fractal").tag(true)
                }
            }
            Section {
                Button("Reset to TJR") { rules = StrategyRules() }
                Text("Tuning these until a few trades look good proves nothing.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
