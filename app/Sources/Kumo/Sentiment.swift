import Foundation

/// What `/sentiment` returns: one row per day with news.
nonisolated struct Sentiment: Decodable, Equatable {
    struct Day: Decodable, Equatable {
        let ts: Int
        let tone: Double
        let articles: Int

        var date: Date { Date(timeIntervalSince1970: TimeInterval(ts)) }
    }

    let term: String
    let stale: Bool
    let days: [Day]

    static func decode(_ data: Data) throws -> Sentiment {
        try JSONDecoder().decode(Sentiment.self, from: data)
    }
}

/// Which days to summarize. Presets count back from the newest day with news.
nonisolated enum SentimentRange: String, CaseIterable, Identifiable {
    case day, week, month, custom

    static let key = "sentimentRange"
    static let fromKey = "sentimentFrom"
    static let toKey = "sentimentTo"

    var id: Self { self }

    var title: String {
        switch self {
        case .day: "1d"
        case .week: "7d"
        case .month: "30d"
        case .custom: "Custom"
        }
    }

    var length: Int? {
        switch self {
        case .day: 1
        case .week: 7
        case .month: 30
        case .custom: nil
        }
    }

    func days(
        _ all: [Sentiment.Day], from: Date, to: Date, calendar: Calendar = .current
    ) -> [Sentiment.Day] {
        if let length {
            return Array(all.suffix(length))
        }
        let end = calendar.dateInterval(of: .day, for: to)?.end ?? to
        return all.filter { $0.date >= calendar.startOfDay(for: from) && $0.date < end }
    }
}

nonisolated struct SentimentSummary: Equatable {
    /// Average tone with each day counted by how many articles it rests on.
    let tone: Double
    let articles: Int

    init?(_ days: [Sentiment.Day]) {
        let total = days.reduce(0) { $0 + $1.articles }
        guard total > 0 else { return nil }
        tone = days.reduce(0) { $0 + $1.tone * Double($1.articles) } / Double(total)
        articles = total
    }

    /// GDELT tones sit mostly between -3 and 3, so a full point either way stands out.
    var label: String {
        tone > 1 ? "Positive" : tone < -1 ? "Negative" : "Neutral"
    }
}
