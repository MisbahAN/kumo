import Foundation
import Testing
import WebKit

@testable import Kumo

@MainActor
/// Drives the real chart page off-screen.
struct ChartSwitchingTests {
    @Test func switchingAndDaylightSaving() async throws {
        let page = WebPage()
        for try await _ in page.load(html: try ChartPage.html()) {}
        let script = """
            chart.applyOptions({ autoSize: false, width: 900, height: 500 });
            const make = (start, step, n) => JSON.stringify(Array.from({ length: n }, (_, i) =>
              ({ ts: start + i * step, open: 10, high: 11, low: 9, close: 10, volume: 1 })));
            const u = (m, d) => Date.UTC(2026, m, d, 15) / 1000;
            const out = [];
            const notice = () => document.getElementById("notice");
            const state = (label) => {
              let error = "";
              try { chart.takeScreenshot(); } catch (e) { error = e.message; }
              const v = chart.timeScale().getVisibleLogicalRange();
              const m = barTimes[Math.max(0, Math.min(barTimes.length - 1, Math.round((v.from + v.to) / 2)))];
              out.push([label, new Date(m * 1000).toISOString().slice(0, 10), Math.round(v.to - v.from),
                notice().hidden ? "-" : notice().textContent, error].join(" | "));
            };
            const hourly = make(u(0, 5), 3600, 6000), quarter = make(u(7, 3), 900, 4000);
            show(hourly, true, false, false, "1h"); chart.takeScreenshot();
            const at = barTimes.findIndex((ts) => ts >= u(3, 10));
            chart.timeScale().setVisibleLogicalRange({ from: at - 40, to: at + 40 });
            state("1h on april 10");
            show(quarter, true, true, false, "15m"); state("to 15m");
            show(hourly, true, true, false, "1h"); state("back to 1h");
            show(make(u(9, 25), 900, 2000), true, false, false, "15m"); state("across fall-back");
            return out.join("\\n");
            """
        let result = try await page.callJavaScript(script) as? String
        let lines = try #require(result).split(separator: "\n").map(String.init)
        #expect(lines.count == 4)
        #expect(lines[0] == "1h on april 10 | 2026-04-10 | 80 | - | ")
        #expect(lines[1].hasPrefix("to 15m | 2026-08-03 | 80 | 15m candles start Aug 3, 2026"))
        // The wanted date was held, so going back returns to it.
        #expect(lines[2] == "back to 1h | 2026-04-10 | 80 | - | ")
        // No error from the repeated hour.
        #expect(lines[3].hasSuffix("| - | "))
    }
}
