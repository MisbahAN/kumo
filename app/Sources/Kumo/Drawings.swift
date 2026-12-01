import SwiftUI
import WebKit

/// Keeps each symbol's drawings between launches. The chart page owns their format.
final class DrawingStore: NSObject, WKScriptMessageHandler {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func json(for symbol: String) -> String {
        defaults.string(forKey: "drawings.\(symbol)") ?? ""
    }

    func save(_ json: String, for symbol: String) {
        defaults.set(json, forKey: "drawings.\(symbol)")
    }

    func userContentController(
        _ controller: WKUserContentController, didReceive message: WKScriptMessage
    ) {
        guard let body = message.body as? [String: String],
            let symbol = body["symbol"], let json = body["json"]
        else { return }
        save(json, for: symbol)
    }
}

/// The library's tool kinds, grouped like TradingView's rail.
/// Left out: `image` and `table`, which need editors of their own.
enum DrawingTools {
    static let groups: [(title: String, kinds: [String])] = [
        (
            "Lines",
            [
                "trend-line", "ray", "extended-line", "info-line", "trend-angle",
                "horizontal-line", "horizontal-ray", "vertical-line", "cross-line",
                "parallel-channel", "disjoint-channel", "flat-top-bottom", "regression-trend",
            ]
        ),
        (
            "Fibonacci, Gann, pitchforks",
            [
                "fib-retracement", "trend-based-fib-extension", "fib-channel", "fib-time-zone",
                "fib-speed-resistance-fan", "trend-based-fib-time", "fib-circles", "fib-spiral",
                "fib-speed-resistance-arcs", "fib-wedge", "pitchfan", "pitchfork",
                "schiff-pitchfork", "modified-schiff-pitchfork", "inside-pitchfork", "gann-box",
                "gann-square-fixed", "gann-square", "gann-fan",
            ]
        ),
        (
            "Patterns and cycles",
            [
                "xabcd-pattern", "cypher-pattern", "head-and-shoulders", "abcd-pattern",
                "triangle-pattern", "three-drives-pattern", "elliott-impulse",
                "elliott-correction", "elliott-triangle", "elliott-double-combo",
                "elliott-triple-combo", "cyclic-lines", "time-cycles", "sine-line",
            ]
        ),
        (
            "Forecast and measure",
            [
                "long-position", "short-position", "position-forecast", "bar-pattern",
                "ghost-feed", "sector", "anchored-vwap", "fixed-range-volume-profile",
                "anchored-volume-profile", "price-range", "date-range", "date-and-price-range",
            ]
        ),
        (
            "Shapes",
            [
                "brush", "highlighter", "arrow-marker", "arrow", "arrow-mark-up",
                "arrow-mark-down", "rectangle", "rotated-rectangle", "path", "circle", "ellipse",
                "polyline", "triangle", "arc", "curve", "double-curve",
            ]
        ),
        (
            "Text and notes",
            [
                "text", "note", "price-note", "pin", "callout", "comment", "price-label",
                "signpost", "flag-mark", "font-icon",
            ]
        ),
    ]

    static func title(_ kind: String) -> String {
        let words = kind.replacingOccurrences(of: "-", with: " ")
        return words.prefix(1).uppercased() + words.dropFirst()
    }
}

struct DrawingMenu: View {
    let arm: (String?) -> Void
    let removeAll: () -> Void

    @State private var isConfirmingRemoval = false

    var body: some View {
        Menu("Draw", systemImage: "pencil.and.outline") {
            Button("Cursor") { arm(nil) }
            ForEach(DrawingTools.groups, id: \.title) { group in
                Menu(group.title) {
                    ForEach(group.kinds, id: \.self) { kind in
                        Button(DrawingTools.title(kind)) { arm(kind) }
                    }
                }
            }
            Divider()
            Button("Remove All Drawings…", role: .destructive) { isConfirmingRemoval = true }
        }
        .confirmationDialog(
            "Remove every drawing on this symbol?", isPresented: $isConfirmingRemoval
        ) {
            Button("Remove All", role: .destructive, action: removeAll)
        }
    }
}
