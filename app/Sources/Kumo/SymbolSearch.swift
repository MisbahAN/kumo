import SwiftUI

/// The popover behind the symbol button: type a ticker or a name, pick a result.
struct SymbolSearch: View {
    let backend: Backend
    let pick: (String) -> Void

    @State private var query = ""
    @State private var matches: [SymbolMatch] = []
    @State private var message = "Type a ticker or a company name"
    @FocusState private var isTyping: Bool

    var body: some View {
        VStack(spacing: 0) {
            TextField("Search any ticker", text: $query)
                .textFieldStyle(.roundedBorder)
                .focused($isTyping)
                .onSubmit {
                    if let first = matches.first { pick(first.symbol) }
                }
                .padding(10)
            List(matches) { match in
                Button {
                    pick(match.symbol)
                } label: {
                    HStack {
                        Text(match.symbol).fontWeight(.semibold)
                        Text(match.name).lineLimit(1).foregroundStyle(.secondary)
                        Spacer()
                        Text(match.exchange).font(.caption).foregroundStyle(.secondary)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .overlay {
                if matches.isEmpty { Text(message).foregroundStyle(.secondary) }
            }
        }
        .frame(width: 420, height: 360)
        .onAppear { isTyping = true }
        .task(id: query) { await search() }
    }

    private func search() async {
        matches = []
        guard !query.isEmpty else {
            message = "Type a ticker or a company name"
            return
        }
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
