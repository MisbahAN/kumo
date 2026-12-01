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

/// Sidebar: the watchlist, or search results while the search field has text.
struct Watchlist: View {
    let backend: Backend
    @Binding var selection: String

    @AppStorage(SavedSymbols.key) private var stored = SavedSymbols.defaults
    @State private var query = ""
    @State private var matches: [SymbolMatch] = []
    @State private var searchMessage = ""

    private var saved: SavedSymbols { SavedSymbols(stored: stored) }

    var body: some View {
        List(selection: rowSelection) {
            if query.isEmpty {
                ForEach(saved.symbols, id: \.self) { symbol in
                    Text(symbol)
                        .contextMenu {
                            Button("Remove from Watchlist") { remove(symbol) }
                        }
                }
            } else {
                ForEach(matches) { match in
                    VStack(alignment: .leading) {
                        Text(match.symbol)
                        Text("\(match.name) · \(match.exchange)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .tag(match.symbol)
                }
                if matches.isEmpty {
                    Text(searchMessage).foregroundStyle(.secondary)
                }
            }
        }
        .searchable(text: $query, placement: .sidebar, prompt: "Search any ticker")
        .onSubmit(of: .search) {
            if let first = matches.first { pick(first.symbol) }
        }
        .task(id: query) { await search() }
    }

    private var rowSelection: Binding<String?> {
        Binding {
            query.isEmpty ? selection : nil
        } set: { symbol in
            if let symbol { pick(symbol) }
        }
    }

    private func pick(_ symbol: String) {
        var list = saved
        list.add(symbol)
        stored = list.stored
        selection = symbol
        query = ""
    }

    private func remove(_ symbol: String) {
        var list = saved
        list.remove(symbol)
        stored = list.stored
        if selection == symbol, let next = list.symbols.first { selection = next }
    }

    private func search() async {
        matches = []
        guard !query.isEmpty, case .running(let client) = backend.state else {
            searchMessage = query.isEmpty ? "" : backend.state.summary
            return
        }
        searchMessage = "Searching…"
        do {
            // Waits for a pause in typing: the next keystroke cancels this task.
            try await Task.sleep(for: .milliseconds(300))
            let found = try await client.search(query)
            try Task.checkCancellation()
            matches = found
            searchMessage = "No matches"
        } catch {
            if !Task.isCancelled { searchMessage = "Search failed" }
        }
    }
}
