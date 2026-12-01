import JavaScriptCore
import Testing

@testable import Kumo

@MainActor
struct PlaceViewTests {
    /// Runs the page's own `placeView` on its own.
    private func place(_ call: String) throws -> String {
        let html = try ChartPage.html()
        let start = try #require(html.range(of: "  function placeView("))
        let end = try #require(html.range(of: "  function show(candles"))
        let context = try #require(JSContext())
        context.evaluateScript(String(html[start.lowerBound..<end.lowerBound]))
        let script = "const p = \(call); [p.from, p.to, p.missing].join()"
        return try #require(context.evaluateScript(script)?.toString())
    }

    @Test func keepsZoomAroundTheWantedDate() throws {
        #expect(try place("placeView([10,20,30,40,50,60,70,80], 50, 4)") == "2,6,false")
        #expect(try place("placeView([10,20,30,40,50,60,70,80], null, 4)") == "9,13,false")
    }

    @Test func saysWhenTheDataStartsAfterTheDate() throws {
        #expect(try place("placeView([100,200,300], 50, 10)") == "-5,5,true")
    }
}
