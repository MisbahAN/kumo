import Foundation
import JavaScriptCore
import Testing

@testable import Kumo

@MainActor
struct OverlayTests {
    private let data = """
        {"gaps":[{"ts":60,"first_ts":0,"used_ts":null,"direction":"up","low":1,"high":3,"unfilled_low":1,"unfilled_high":2,
        "dead_ts":null}],"order_blocks":[],"swings":[],"breaks":[],"sweeps":[],
        "equilibria":[{"ts":60,"direction":"up","low":2,"high":8,"price":5},
        {"ts":120,"direction":"up","low":2,"high":10,"price":6}],"sessions":[]}
        """

    private func shapes(_ names: [String]) throws -> [[String: Any]] {
        let context = try #require(JSContext())
        context.evaluateScript(try ChartPage.overlaysScript())
        // A Swift string array prints as a valid JavaScript array.
        let call = "overlayShapes(\(data), \(names))"
        return try #require(context.evaluateScript(call)?.toArray() as? [[String: Any]])
    }

    @Test func gapSpansBothWicksFromTheFirstCandle() throws {
        let gap = try #require(try shapes(["gaps"]).first)
        #expect(gap["from"] as? Int == 0)
        #expect(gap["bottom"] as? Int == 1)
        #expect(gap["top"] as? Int == 3)
        #expect(gap["to"] is NSNull)
    }

    @Test func equilibriumShowsOnlyTheCurrentRange() throws {
        let lines = try shapes(["equilibrium"])
        #expect(lines.map { $0["top"] as? Int } == [2, 6, 10])
        #expect(lines.map { $0["from"] as? Int } == [60, 60, 60])
        #expect(lines.map { $0["text"] as? String } == ["0%", "50%", "100%"])
    }

    @Test func rangeHidesOverlaysThatStartOutsideIt() throws {
        let context = try #require(JSContext())
        context.evaluateScript(try ChartPage.overlaysScript())
        let call = "overlayShapes(\(data), ['equilibrium'], { from: 100, to: null }).length"
        #expect(context.evaluateScript(call)?.toInt32() == 0)
    }

    @Test func customRangeCoversWholeDays() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let noon = Date(timeIntervalSince1970: 43_200)
        var choice = OverlayRange.Choice(
            range: .custom, count: 3, unit: .hours, from: noon, to: noon)
        let days = OverlayRange.bounds(choice, latest: noon, calendar: calendar)
        #expect(days.from == 0)
        #expect(days.to == 86_399)
        choice.range = .all
        #expect(OverlayRange.bounds(choice, latest: noon).from == nil)
    }

    @Test(arguments: zip(OverlayRange.Unit.allCases, [3_600, 86_400, 604_800]))
    func recentRangeCountsBackFromTheLatestBar(unit: OverlayRange.Unit, seconds: Int) {
        let latest = Date(timeIntervalSince1970: 10_000_000)
        let choice = OverlayRange.Choice(
            range: .recent, count: 2, unit: unit, from: latest, to: latest)
        let bounds = OverlayRange.bounds(choice, latest: latest)
        #expect(bounds.from == 10_000_000 - 2 * seconds)
        #expect(bounds.to == nil)
    }

    @Test func sessionsGetARedStartLine() throws {
        let context = try #require(JSContext())
        context.evaluateScript(try ChartPage.overlaysScript())
        let session = "{sessions:[{name:'london',start_ts:60,end_ts:120,high:2,low:1}]}"
        let call = "overlayShapes(\(session), ['sessions']).filter((s) => s.kind === 'vline')"
        let lines = try #require(context.evaluateScript(call)?.toArray() as? [[String: Any]])
        #expect(lines.map { $0["color"] as? String } == ["#f23645"])
    }

    @Test func hiddenSessionsAreLeftOut() throws {
        let context = try #require(JSContext())
        context.evaluateScript(try ChartPage.overlaysScript())
        let sessions = ["asia", "ny_open"]
            .map { "{name:'\($0)',start_ts:60,end_ts:120,high:2,low:1}" }.joined(separator: ",")
        let call = """
            overlayShapes({sessions:[\(sessions)]}, ['sessions','hide:asia'])
            .filter((s) => s.kind === 'box').map((s) => s.text).join()
            """
        #expect(context.evaluateScript(call)?.toString() == "NY open")
    }

    @Test func sweepIsALineFromTheSweptLevel() throws {
        let context = try #require(JSContext())
        context.evaluateScript(try ChartPage.overlaysScript())
        let call = """
            const [s] = overlayShapes(
              {sweeps:[{ts:300,level_ts:60,side:'high',level:5,source:'equal'}]}, ['sweeps']);
            const swing = {ts:300,level_ts:60,side:'low',level:5,source:'swing'};
            const hidden = overlayShapes({sweeps:[swing]}, ['sweeps']).length;
            const shown = overlayShapes({sweeps:[swing]}, ['sweeps','swingSweeps']).length;
            [s.kind, s.from, s.to, s.text, hidden, shown].join('|')
            """
        #expect(context.evaluateScript(call)?.toString() == "line|60|300|Swept equal highs|0|1")
    }

    @Test func usedZonesShowOnlyInARevealedRegion() throws {
        let context = try #require(JSContext())
        context.evaluateScript(try ChartPage.overlaysScript())
        let call = """
            const gap = (first_ts, used_ts) => ({ first_ts, used_ts, direction: 'up',
              low: 1, high: 2 });
            const data = { gaps: [gap(10, 20), gap(30, null)] };
            const count = (reveal) => overlayShapes(data, ['gaps'], {}, {}, reveal).length;
            [count(null), count({ from: 0, to: 15 })].join()
            """
        #expect(context.evaluateScript(call)?.toString() == "1,2")
    }

    @Test func scrolledBackShowsWhatWasLiveThen() throws {
        let context = try #require(JSContext())
        context.evaluateScript(try ChartPage.overlaysScript())
        let call = """
            const gap = (first_ts, used_ts) => ({ first_ts, used_ts, direction: 'up',
              low: 1, high: 2 });
            const data = { gaps: [gap(10, 50), gap(90, null)] };
            const shown = (asOf) => overlayShapes(data, ['gaps'], {from: 80}, {}, null, asOf)
              .map((s) => s.from + (s.text || 'used')).join();
            [shown(null), shown(40)].join(' ')
            """
        #expect(context.evaluateScript(call)?.toString() == "90FVG 10FVG")
    }

    @Test func disabledOverlaysDrawNothing() throws {
        #expect(try shapes([]).isEmpty)
    }
}
