import Foundation

/// Which stretch of history gets overlays. Candles are never hidden.
enum OverlayRange: String, CaseIterable, Identifiable {
    case month, quarter, halfYear, year, all
    /// The last N hours, days or weeks.
    case recent
    case custom

    static let key = "overlayRange"
    static let countKey = "overlayCount"
    static let unitKey = "overlayUnit"
    static let fromKey = "overlayFrom"
    static let toKey = "overlayTo"
    static let presets: [OverlayRange] = [.month, .quarter, .halfYear, .year, .all]

    var id: Self { self }

    var title: String {
        switch self {
        case .month: "1 month"
        case .quarter: "3 months"
        case .halfYear: "6 months"
        case .year: "1 year"
        case .all: "All"
        case .recent: "Last…"
        case .custom: "Dates"
        }
    }

    enum Unit: String, CaseIterable, Identifiable {
        case hours, days, weeks

        var id: Self { self }

        var seconds: Int {
            switch self {
            case .hours: 3_600
            case .days: 86_400
            case .weeks: 7 * 86_400
            }
        }
    }

    /// What the user set; the parts a range doesn't use are ignored.
    struct Choice: Equatable {
        var range: OverlayRange
        var count: Int
        var unit: Unit
        var from: Date
        var to: Date
    }

    /// Unix seconds; nil leaves that side open. Relative ranges count back from `latest`,
    /// the newest bar, so a closed market doesn't empty them. Custom days count in full.
    static func bounds(
        _ choice: Choice, latest: Date, calendar: Calendar = .current
    ) -> (from: Int?, to: Int?) {
        func monthsAgo(_ months: Int) -> Int? {
            calendar.date(byAdding: .month, value: -months, to: latest)
                .map { Int($0.timeIntervalSince1970) }
        }
        switch choice.range {
        case .month: return (monthsAgo(1), nil)
        case .quarter: return (monthsAgo(3), nil)
        case .halfYear: return (monthsAgo(6), nil)
        case .year: return (monthsAgo(12), nil)
        case .all: return (nil, nil)
        case .recent:
            return (Int(latest.timeIntervalSince1970) - choice.count * choice.unit.seconds, nil)
        case .custom:
            let end = calendar.dateInterval(of: .day, for: choice.to)?.end ?? choice.to
            return (
                Int(calendar.startOfDay(for: choice.from).timeIntervalSince1970),
                Int(end.timeIntervalSince1970) - 1
            )
        }
    }
}
