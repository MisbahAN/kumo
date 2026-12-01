import SwiftUI

/// The Chart menu: ⌘1 to ⌘8 for timeframes, ⌘↑ and ⌘↓ through the watchlist.
struct ChartCommands: Commands {
    @AppStorage(Timeframe.key) private var timeframe = Timeframe.d1
    @AppStorage("symbol") private var symbol = "NVDA"
    @AppStorage(SavedSymbols.key) private var watchlist = SavedSymbols.defaults

    var body: some Commands {
        CommandMenu("Chart") {
            ForEach(Array(Timeframe.allCases.enumerated()), id: \.element) { i, choice in
                Button(choice.rawValue) { timeframe = choice }
                    .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")))
            }
            Divider()
            Button("Previous Symbol") { move(-1) }
                .keyboardShortcut(.upArrow)
            Button("Next Symbol") { move(1) }
                .keyboardShortcut(.downArrow)
        }
    }

    private func move(_ step: Int) {
        symbol = SavedSymbols(stored: watchlist).neighbor(of: symbol, step: step) ?? symbol
    }
}
