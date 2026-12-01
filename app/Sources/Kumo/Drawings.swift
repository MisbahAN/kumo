import SwiftUI
import WebKit

/// Keeps each symbol's drawings between launches. The chart page owns their format.
@Observable
final class DrawingStore: NSObject, WKScriptMessageHandler {
    @ObservationIgnored private let defaults: UserDefaults
    /// The tool waiting for clicks on the chart, so the rail can highlight it.
    private(set) var armedTool: String?
    /// True while the chart is picking or showing a region of past zones.
    private(set) var isRevealing = false

    /// Posted with the symbol as `object`, so a second chart of it can reload.
    static let saved = Notification.Name("drawingsSaved")

    /// A second chart only shows drawings, so two pages never overwrite each other.
    @ObservationIgnored private let isReadOnly: Bool

    init(defaults: UserDefaults = .standard, isReadOnly: Bool = false) {
        self.defaults = defaults
        self.isReadOnly = isReadOnly
    }

    func json(for symbol: String) -> String {
        defaults.string(forKey: "drawings.\(symbol)") ?? ""
    }

    func save(_ json: String, for symbol: String) {
        guard !isReadOnly else { return }
        defaults.set(json, forKey: "drawings.\(symbol)")
        NotificationCenter.default.post(name: Self.saved, object: symbol)
    }

    func userContentController(
        _ controller: WKUserContentController, didReceive message: WKScriptMessage
    ) {
        guard let body = message.body as? [String: String] else { return }
        if let tool = body["tool"] {
            armedTool = tool.isEmpty ? nil : tool
        } else if let reveal = body["reveal"] {
            isRevealing = reveal != "off"
        } else if let symbol = body["symbol"], let json = body["json"] {
            save(json, for: symbol)
        }
    }
}

/// The library's tool kinds, grouped like TradingView's rail.
/// Left out: `image` and `table`, which need editors of their own.
enum DrawingTools {
    static let groups: [(title: String, icon: String, kinds: [String])] = [
        (
            "Lines", "line.diagonal",
            [
                "trend-line", "ray", "extended-line", "info-line", "trend-angle",
                "horizontal-line", "horizontal-ray", "vertical-line", "cross-line",
                "parallel-channel", "disjoint-channel", "flat-top-bottom", "regression-trend",
            ]
        ),
        (
            "Fibonacci, Gann, pitchforks", "line.3.horizontal",
            [
                "fib-retracement", "trend-based-fib-extension", "fib-channel", "fib-time-zone",
                "fib-speed-resistance-fan", "trend-based-fib-time", "fib-circles", "fib-spiral",
                "fib-speed-resistance-arcs", "fib-wedge", "pitchfan", "pitchfork",
                "schiff-pitchfork", "modified-schiff-pitchfork", "inside-pitchfork", "gann-box",
                "gann-square-fixed", "gann-square", "gann-fan",
            ]
        ),
        (
            "Patterns and cycles", "point.3.connected.trianglepath.dotted",
            [
                "xabcd-pattern", "cypher-pattern", "head-and-shoulders", "abcd-pattern",
                "triangle-pattern", "three-drives-pattern", "elliott-impulse",
                "elliott-correction", "elliott-triangle", "elliott-double-combo",
                "elliott-triple-combo", "cyclic-lines", "time-cycles", "sine-line",
            ]
        ),
        (
            "Forecast and measure", "chart.line.uptrend.xyaxis",
            [
                "long-position", "short-position", "position-forecast", "bar-pattern",
                "ghost-feed", "sector", "anchored-vwap", "fixed-range-volume-profile",
                "anchored-volume-profile", "price-range", "date-range", "date-and-price-range",
            ]
        ),
        (
            "Shapes", "paintbrush.pointed",
            [
                "brush", "highlighter", "arrow-marker", "arrow", "arrow-mark-up",
                "arrow-mark-down", "rectangle", "rotated-rectangle", "path", "circle", "ellipse",
                "polyline", "triangle", "arc", "curve", "double-curve",
            ]
        ),
        (
            "Text and notes", "character",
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

/// The vertical tool strip left of the chart: one flyout per group, as in TradingView.
struct DrawingRail: View {
    let armedTool: String?
    let arm: (String?) -> Void
    let isRevealing: Bool
    let toggleReveal: () -> Void
    let removeAll: () -> Void

    @State private var isConfirmingRemoval = false

    var body: some View {
        VStack(spacing: 4) {
            Button {
                arm(nil)
            } label: {
                icon("cursorarrow", isActive: armedTool == nil)
            }
            .help("Cursor")
            ForEach(DrawingTools.groups, id: \.title) { group in
                Menu {
                    Section(group.title) {
                        ForEach(group.kinds, id: \.self) { kind in
                            Button(DrawingTools.title(kind)) { arm(kind) }
                        }
                    }
                } label: {
                    icon(group.icon, isActive: group.kinds.contains(armedTool ?? ""))
                }
                .menuIndicator(.hidden)
                .help(group.title)
            }
            Divider().frame(width: 22)
            Button {
                arm("date-and-price-range")
            } label: {
                icon("ruler", isActive: false)
            }
            .help("Measure")
            Button(action: toggleReveal) {
                icon("clock.arrow.circlepath", isActive: isRevealing)
            }
            .help("Show past zones: drag across the chart (or ⌥-drag)")
            Button {
                isConfirmingRemoval = true
            } label: {
                icon("trash", isActive: false)
            }
            .help("Remove all drawings")
            Spacer()
        }
        .buttonStyle(.plain)
        .menuStyle(.button)
        .padding(.vertical, 8)
        .frame(width: 40)
        .confirmationDialog(
            "Remove every drawing on this symbol?", isPresented: $isConfirmingRemoval
        ) {
            Button("Remove All", role: .destructive, action: removeAll)
        }
    }

    private func icon(_ name: String, isActive: Bool) -> some View {
        Image(systemName: name)
            .font(.system(size: 15))
            .foregroundStyle(isActive ? Color.accentColor : Color.primary)
            .frame(width: 30, height: 30)
            .background(
                isActive ? Color.accentColor.opacity(0.12) : .clear, in: .rect(cornerRadius: 6)
            )
            .contentShape(.rect)
    }
}
