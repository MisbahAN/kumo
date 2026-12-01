import Foundation

/// The chart's web page, with the vendored library inlined.
enum ChartPage {
    static func html() throws -> String {
        let page = try text("chart", "html")
        return page.replacingOccurrences(
            of: "/*LIBRARY*/", with: try text("lightweight-charts", "js")
        )
        .replacingOccurrences(of: "/*OVERLAYS*/", with: try overlaysScript())
        .replacingOccurrences(of: "/*DRAWING_LIBRARY*/", with: try drawingLibrary())
        .replacingOccurrences(of: "/*DRAWINGS*/", with: try text("drawings", "js"))
        .replacingOccurrences(of: "/*STYLER*/", with: try text("styler", "js"))
    }

    static func overlaysScript() throws -> String {
        try text("overlays", "js")
    }

    static func drawingLibrary() throws -> String {
        try text("lightweight-charts-drawing", "js")
    }

    private static func text(_ name: String, _ type: String) throws -> String {
        // The bundled app keeps resources in Contents/Resources; swift run and tests don't.
        let url =
            Bundle.main.url(forResource: name, withExtension: type)
            ?? Bundle.module.url(
                forResource: name, withExtension: type, subdirectory: "Resources")
        guard let url else { throw CocoaError(.fileNoSuchFile) }
        return try String(contentsOf: url, encoding: .utf8)
    }
}

enum CandleColors: String, CaseIterable, Identifiable {
    case blueBlack = "Blue / Black"
    case greenRed = "Green / Red"

    static let key = "candleColors"

    var id: Self { self }
    var up: String { self == .greenRed ? "#089981" : "#2962ff" }
    var down: String { self == .greenRed ? "#f23645" : "#131722" }
}
