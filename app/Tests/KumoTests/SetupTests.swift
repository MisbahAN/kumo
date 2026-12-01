import JavaScriptCore
import Testing

@testable import Kumo

@MainActor
struct SetupTests {
    @Test func tradeDrawsRewardAndRiskAroundTheEntry() throws {
        let context = try #require(JSContext())
        context.evaluateScript(try ChartPage.overlaysScript())
        let call = """
            setupShapes(
              [{direction:'down', entry_ts:60, entry:100, stop:105, target:90, end_ts:null}],
              {takeProfit:'#111111', stopLoss:'#222222'}
            ).map((s) => [s.kind, s.text, s.bottom, s.top, s.color].join(' ')).join('|')
            """
        #expect(
            context.evaluateScript(call)?.toString()
                == "box TP 2.0R 90 100 #111111|box SL 100 105 #222222|"
                + "line Short entry 100 100 #131722")
    }

    @Test func tradesAreGreenAndRedByDefault() {
        #expect(OverlayColors().nameToHex["takeProfit"] == "#089981")
        #expect(OverlayColors().nameToHex["stopLoss"] == "#f23645")
    }

    @Test func colorsSurviveStorage() {
        var colors = OverlayColors()
        colors[.stopLoss] = "#ff0000"
        #expect(OverlayColors(rawValue: colors.rawValue) == colors)
        #expect(colors.nameToHex["stopLoss"] == "#ff0000")
        #expect(OverlayColors(rawValue: "#000000") == nil)
    }
}
