import Foundation
import Testing

@testable import Kumo

@MainActor
struct SentimentTests {
    private func day(_ number: Int, _ tone: Double, _ articles: Int) -> Sentiment.Day {
        Sentiment.Day(ts: number * 86_400, tone: tone, articles: articles)
    }

    @Test func summaryWeighsDaysByArticleCount() throws {
        let summary = try #require(SentimentSummary([day(1, 4, 1), day(2, -2, 9)]))
        #expect(summary.tone == -1.4)
        #expect(summary.articles == 10)
        #expect(summary.label == "Negative")
        #expect(SentimentSummary([]) == nil)
    }

    @Test func presetsCountBackFromTheNewestDayWithNews() {
        let all = (1...40).map { day($0, 0, 1) }
        #expect(SentimentRange.week.days(all, from: .now, to: .now).map(\.ts).first == 34 * 86_400)
        #expect(SentimentRange.month.days(all, from: .now, to: .now).count == 30)
    }

    @Test func customRangeKeepsWholeDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let all = (1...5).map { day($0, 0, 1) }
        let from = Date(timeIntervalSince1970: 2 * 86_400 + 3_600)
        let to = Date(timeIntervalSince1970: 3 * 86_400 + 7_200)
        let kept = SentimentRange.custom.days(all, from: from, to: to, calendar: calendar)
        #expect(kept.map(\.ts) == [2 * 86_400, 3 * 86_400])
    }

    @Test func decodesTheApi() throws {
        let json =
            #"{"term":"NVIDIA","stale":true,"days":[{"ts":86400,"tone":-0.5,"articles":12}]}"#
        let found = try Sentiment.decode(Data(json.utf8))
        #expect(found.stale)
        #expect(found.days.first?.articles == 12)
    }
}
