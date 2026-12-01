import AppKit
import Foundation
import JavaScriptCore
import Testing

@testable import Kumo

@MainActor
struct DrawingTests {
    @Test func everyMenuToolExistsInTheLibrary() throws {
        let context = try #require(JSContext())
        context.evaluateScript("var self = this;")
        context.evaluateScript(try ChartPage.drawingLibrary())
        let keys = "Object.keys(LightweightChartsDrawing.OVERLAY_SPECS)"
        let known = Set(try #require(context.evaluateScript(keys)?.toArray() as? [String]))
        let offered = DrawingTools.groups.flatMap(\.kinds)
        #expect(Set(offered).count == offered.count)
        #expect(known.subtracting(offered) == ["image", "table"])
        #expect(Set(offered).isSubset(of: known))
    }

    @Test func everyGroupHasAnIcon() {
        for group in DrawingTools.groups {
            #expect(NSImage(systemSymbolName: group.icon, accessibilityDescription: nil) != nil)
        }
    }

    @Test func drawingsAreKeptPerSymbol() throws {
        let name = "kumo-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = DrawingStore(defaults: defaults)
        store.save("[1]", for: "NVDA")
        #expect(store.json(for: "NVDA") == "[1]")
        #expect(store.json(for: "MU").isEmpty)
    }

    @Test func aSecondChartNeverOverwritesDrawings() throws {
        let name = "kumo-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        DrawingStore(defaults: defaults).save("[1]", for: "NVDA")
        DrawingStore(defaults: defaults, isReadOnly: true).save("[]", for: "NVDA")
        #expect(DrawingStore(defaults: defaults).json(for: "NVDA") == "[1]")
    }
}
