import SwiftUI

/// The category chips. Raw values are the type names Yahoo returns.
enum SymbolFilter: CaseIterable, Identifiable {
    case all, stocks, funds, futures, forex, crypto, indices

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "All"
        case .stocks: "Stocks"
        case .funds: "Funds"
        case .futures: "Futures"
        case .forex: "Forex"
        case .crypto: "Crypto"
        case .indices: "Indices"
        }
    }

    func keeps(_ kind: String) -> Bool {
        switch self {
        case .all: true
        case .stocks: kind == "Equity"
        case .funds: kind == "ETF" || kind == "Fund"
        case .futures: kind == "Futures"
        case .forex: kind == "Currency"
        case .crypto: kind == "Cryptocurrency"
        case .indices: kind == "Index"
        }
    }
}

/// The grey capsule in the toolbar.
struct SearchPill: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Search", systemImage: "magnifyingglass")
                .labelStyle(.titleAndIcon)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .frame(minWidth: 130, alignment: .leading)
        }
    }
}

/// A large centered panel: search field, category chips, results.
struct SymbolSearch: View {
    let backend: Backend
    let pick: (String) -> Void
    let close: () -> Void

    @AppStorage(SavedSymbols.key) private var stored = SavedSymbols.defaults
    @State private var query = ""
    @State private var filter = SymbolFilter.all
    @State private var matches: [SymbolMatch] = []
    @State private var message = ""
    @FocusState private var isTyping: Bool

    /// With nothing typed, the watchlist is offered.
    private var rows: [SymbolMatch] {
        guard query.isEmpty else { return matches.filter { filter.keeps($0.kind) } }
        return SavedSymbols(stored: stored).symbols.map {
            SymbolMatch(symbol: $0, name: "In your watchlist", exchange: "", kind: "")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            field
            HStack(spacing: 8) {
                ForEach(SymbolFilter.allCases) { chip($0) }
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(rows) { row($0) }
                }
            }
            .overlay {
                if rows.isEmpty { Text(message).foregroundStyle(.secondary) }
            }
        }
        .padding(20)
        .frame(width: 660)
        .frame(maxHeight: 640)
        // The shadow belongs to the panel, not to every label on it.
        .background(.white.shadow(.drop(radius: 24)), in: .rect(cornerRadius: 22))
        .padding(.vertical, 16)
        .onAppear { isTyping = true }
        .onExitCommand(perform: close)
        .task(id: query) { await search() }
    }

    private var field: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").font(.title3)
            TextField("Symbol or company name", text: $query)
                .textFieldStyle(.plain)
                .font(.title3)
                .focused($isTyping)
                .onSubmit {
                    if let first = rows.first { pick(first.symbol) }
                }
            if !query.isEmpty {
                Button("Clear") { query = "" }.foregroundStyle(.secondary)
                Divider().frame(height: 18)
            }
            Button("Close", systemImage: "xmark", action: close).labelStyle(.iconOnly)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(Color(hex: "#f2f2f2"), in: .capsule)
    }

    private func chip(_ choice: SymbolFilter) -> some View {
        Button {
            filter = choice
        } label: {
            Text(choice.title)
                .foregroundStyle(filter == choice ? .white : .black)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Color(hex: filter == choice ? "#131722" : "#f2f2f2"), in: .capsule)
        }
        .buttonStyle(.plain)
    }

    private func row(_ match: SymbolMatch) -> some View {
        Button {
            pick(match.symbol)
        } label: {
            HStack(spacing: 14) {
                SymbolAvatar(symbol: match.symbol)
                VStack(alignment: .leading, spacing: 2) {
                    Text(match.symbol).font(.title3)
                    HStack(spacing: 8) {
                        Text(match.name).lineLimit(1).foregroundStyle(.secondary)
                        if !match.kind.isEmpty {
                            Text(match.kind == "Equity" ? "STOCK" : match.kind.uppercased())
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color(hex: "#ececec"), in: .rect(cornerRadius: 4))
                        }
                    }
                }
                Spacer()
                Text(match.exchange).foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func search() async {
        matches = []
        message = ""
        guard !query.isEmpty else { return }
        guard case .running(let client) = backend.state else {
            message = backend.state.summary
            return
        }
        message = "Searching…"
        do {
            // Waits for a pause in typing: the next keystroke cancels this task.
            try await Task.sleep(for: .milliseconds(300))
            let found = try await client.search(query)
            try Task.checkCancellation()
            matches = found
            message = "No matches"
        } catch {
            if !Task.isCancelled { message = "Search failed" }
        }
    }
}

/// A colored initial. Company logos would need an outside service.
struct SymbolAvatar: View {
    let symbol: String

    private static let colors = [
        "#1f3f73", "#131722", "#d32f2f", "#00796b", "#5e35b1", "#ef6c00", "#2962ff",
    ]

    /// Stable across launches, unlike `hashValue`.
    static func color(for symbol: String) -> String {
        colors[symbol.unicodeScalars.reduce(0) { $0 + Int($1.value) } % colors.count]
    }

    var body: some View {
        Text(symbol.prefix(1))
            .font(.title3.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 36, height: 36)
            .background(Color(hex: Self.color(for: symbol)), in: .circle)
    }
}
