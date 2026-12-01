import SwiftUI

/// What to show for a symbol: an image from Elbstream, or a badge we draw ourselves.
enum SymbolLogo: Equatable {
    case image(path: String)
    case badge(text: String, hex: String)

    /// Free with a visible link back, which `LogoCredit` provides.
    static let host = "https://api.elbstream.com/logos/"

    var url: URL? {
        guard case .image(let path) = self else { return nil }
        return URL(string: Self.host + path + "?format=png&size=128")
    }

    /// Index futures and indices carry their number, as on TradingView.
    private static let badges: [String: SymbolLogo] = [
        "ES=F": .badge(text: "500", hex: "#131722"), "^GSPC": .badge(text: "500", hex: "#b32d38"),
        "NQ=F": .badge(text: "100", hex: "#0d6f9f"), "^NDX": .badge(text: "100", hex: "#0d6f9f"),
        "YM=F": .badge(text: "30", hex: "#1f3f73"), "^DJI": .badge(text: "30", hex: "#1f3f73"),
        "RTY=F": .badge(text: "2000", hex: "#5e35b1"),
        "MES=F": .badge(text: "500", hex: "#131722"),
        "MNQ=F": .badge(text: "100", hex: "#0d6f9f"),
        "GC=F": .image(path: "commodity/gold"), "CL=F": .image(path: "commodity/oil"),
        "NG=F": .image(path: "commodity/natural_gas"),
    ]

    static func of(_ symbol: String) -> SymbolLogo {
        if let known = badges[symbol] { return known }
        let initial = SymbolLogo.badge(
            text: String(SymbolCatalog.ticker(symbol).prefix(1)),
            hex: SymbolAvatar.color(for: symbol))
        if symbol.hasSuffix("=X") {
            let pair = symbol.dropLast(2)
            // Yahoo writes dollar pairs short: `JPY=X` is USD/JPY.
            let (base, quote) =
                pair.count == 6
                ? (pair.prefix(3), pair.suffix(3)) : (Substring("USD"), pair)
            return .image(path: "currency-pair/\(base)/\(quote)")
        }
        if symbol.hasSuffix("-USD") { return .image(path: "crypto/\(symbol.dropLast(4))") }
        // Other futures and indices have no logo to ask for.
        if symbol.hasSuffix("=F") || symbol.hasPrefix("^") { return initial }
        return .image(path: "symbol/\(symbol)")
    }
}

/// The attribution Elbstream asks for wherever its logos appear, at 12 points or more.
struct LogoCredit: View {
    var body: some View {
        if let url = URL(string: "https://elbstream.com") {
            Link("Logos by Elbstream", destination: url)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
    }
}

/// A round logo, falling back to the initial while loading or when there is none.
struct SymbolAvatar: View {
    let symbol: String
    var size: CGFloat = 36

    private static let colors = [
        "#1f3f73", "#131722", "#d32f2f", "#00796b", "#5e35b1", "#ef6c00", "#2962ff",
    ]

    /// Stable across launches, unlike `hashValue`.
    static func color(for symbol: String) -> String {
        colors[symbol.unicodeScalars.reduce(0) { $0 + Int($1.value) } % colors.count]
    }

    var body: some View {
        switch SymbolLogo.of(symbol) {
        case .badge(let text, let hex):
            badge(text, hex)
        case .image:
            AsyncImage(url: SymbolLogo.of(symbol).url) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFit()
                        .background(.white)
                        .clipShape(.circle)
                } else {
                    badge(
                        String(SymbolCatalog.ticker(symbol).prefix(1)),
                        Self.color(for: symbol))
                }
            }
            .frame(width: size, height: size)
        }
    }

    private func badge(_ text: String, _ hex: String) -> some View {
        Text(text)
            .font(.system(size: size * (text.count > 2 ? 0.32 : 0.45), weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color(hex: hex), in: .circle)
    }
}
