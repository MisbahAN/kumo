import Testing

@testable import Kumo

@MainActor
struct ChartPageTests {
    @Test func inlinesTheLibrary() throws {
        let html = try ChartPage.html()
        #expect(!html.contains("/*LIBRARY*/"))
        #expect(html.contains("TradingView Lightweight Charts"))
    }
}
