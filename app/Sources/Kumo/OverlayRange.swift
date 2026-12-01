import Foundation

/// Which stretch of history gets overlays. Candles are never hidden.
enum OverlayRange: String, CaseIterable, Identifiable {
    case month, quarter, halfYear, year, all, custom

    static let key = "overlayRange"
    static let fromKey = "overlayFrom"
    static let toKey = "overlayTo"

    var id: Self { self }

    var title: String {
        switch self {
        case .month: "Last month"
        case .quarter: "Last 3 months"
        case .halfYear: "Last 6 months"
        case .year: "Last year"
        case .all: "All history"
        case .custom: "Custom…"
        }
    }

    /// Unix seconds; nil leaves that side open. Custom days count in full.
    func bounds(
        now: Date, from: Date, to: Date, calendar: Calendar = .current
    ) -> (from: Int?, to: Int?) {
        func monthsAgo(_ months: Int) -> Int? {
            calendar.date(byAdding: .month, value: -months, to: now)
                .map { Int($0.timeIntervalSince1970) }
        }
        switch self {
        case .month: return (monthsAgo(1), nil)
        case .quarter: return (monthsAgo(3), nil)
        case .halfYear: return (monthsAgo(6), nil)
        case .year: return (monthsAgo(12), nil)
        case .all: return (nil, nil)
        case .custom:
            let end = calendar.dateInterval(of: .day, for: to)?.end ?? to
            return (
                Int(calendar.startOfDay(for: from).timeIntervalSince1970),
                Int(end.timeIntervalSince1970) - 1
            )
        }
    }
}
