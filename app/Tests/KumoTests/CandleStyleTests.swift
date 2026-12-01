import SwiftUI
import Testing

@testable import Kumo

@MainActor
struct CandleStyleTests {
    @Test func survivesStorage() {
        var style = CandleStyle.blueBlack
        style[.wickUp] = "#ff0000"
        #expect(CandleStyle(rawValue: style.rawValue) == style)
        #expect(CandleStyle(rawValue: "#000000") == nil)
    }

    @Test func hexRoundTrips() {
        for hex in ["#2962ff", "#131722", "#ffffff", "#089981"] {
            #expect(Color(hex: hex).hex == hex)
        }
    }
}
