import Foundation

nonisolated enum Timeframe: String, CaseIterable, Identifiable {
    case m1 = "1m"
    case m5 = "5m"
    case m15 = "15m"
    case h1 = "1h"
    case h4 = "4h"
    case d1 = "1D"
    case w1 = "1W"
    case mo1 = "1M"

    static let key = "timeframe"

    var id: Self { self }

    var isIntraday: Bool {
        switch self {
        case .m1, .m5, .m15, .h1, .h4: true
        case .d1, .w1, .mo1: false
        }
    }

    /// How far back to ask. Intraday stays inside Yahoo's per-interval limits.
    var lookback: TimeInterval {
        let days: Double =
            switch self {
            case .m1: 7
            case .m5, .m15: 59
            case .h1, .h4: 729
            case .d1: 5 * 365
            case .w1, .mo1: 20 * 365
            }
        return days * 86_400
    }
}

nonisolated struct Candle: Codable, Equatable {
    /// Unix seconds of the bar open.
    let ts: Int
    let open: Double
    let high: Double
    let low: Double
    let close: Double
    let volume: Double
}
