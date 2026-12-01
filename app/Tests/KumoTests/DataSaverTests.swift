import Foundation
import Testing

@testable import Kumo

@MainActor
struct DataSaverTests {
    @Test func dueTwiceADayAtMost() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        #expect(DataSaver.isDue(lastSaved: 0, now: now))
        #expect(!DataSaver.isDue(lastSaved: 1_000_000 - 3_600, now: now))
        #expect(DataSaver.isDue(lastSaved: 1_000_000 - DataSaver.interval, now: now))
    }

    @Test func topUpGetsTheWatchlist() {
        let arguments = DataSaver.arguments(
            database: URL(filePath: "/tmp/c.sqlite"), symbols: ["NVDA", "ES=F"])
        #expect(arguments.suffix(5) == ["top-up", "--db", "/tmp/c.sqlite", "NVDA", "ES=F"])
    }
}
