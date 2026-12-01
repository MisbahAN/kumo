import SwiftUI

/// The saved symbols as one stored string, "NVDA,MU".
struct SavedSymbols: Equatable {
    static let key = "watchlist"
    static let defaults = "NVDA,MU,ES=F,NQ=F"

    var stored: String

    var symbols: [String] { stored.split(separator: ",").map(String.init) }

    mutating func add(_ symbol: String) {
        if !symbols.contains(symbol) { stored = (symbols + [symbol]).joined(separator: ",") }
    }

    mutating func remove(_ symbol: String) {
        stored = symbols.filter { $0 != symbol }.joined(separator: ",")
    }
}

/// Right-hand panel: saved symbols, and a button to keep the one on the chart.
struct Watchlist: View {
    @Binding var selection: String

    @AppStorage(SavedSymbols.key) private var stored = SavedSymbols.defaults

    private var saved: SavedSymbols { SavedSymbols(stored: stored) }

    var body: some View {
        List(selection: rowSelection) {
            Section("Watchlist") {
                ForEach(saved.symbols, id: \.self) { symbol in
                    HStack(spacing: 8) {
                        SymbolAvatar(symbol: symbol).scaleEffect(0.7).frame(width: 26, height: 26)
                        VStack(alignment: .leading) {
                            Text(SymbolCatalog.ticker(symbol)).fontWeight(.medium)
                            Text(SymbolCatalog.name(symbol))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .contextMenu {
                        Button("Remove from Watchlist") { change { $0.remove(symbol) } }
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !saved.symbols.contains(selection) {
                Button("Add \(SymbolCatalog.ticker(selection))", systemImage: "plus") {
                    change { $0.add(selection) }
                }
                .padding(8)
            }
        }
    }

    private var rowSelection: Binding<String?> {
        Binding {
            selection
        } set: {
            if let symbol = $0 { selection = symbol }
        }
    }

    private func change(_ edit: (inout SavedSymbols) -> Void) {
        var list = saved
        edit(&list)
        stored = list.stored
    }
}
