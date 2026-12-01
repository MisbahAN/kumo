import Foundation

/// Names to show for Yahoo symbols, and the list offered before anything is typed.
enum SymbolCatalog {
    static let popular: [SymbolMatch] = [
        stock("MU", "Micron Technology, Inc.", "NASDAQ"),
        stock("NVDA", "NVIDIA Corporation", "NASDAQ"),
        stock("AAPL", "Apple Inc.", "NASDAQ"),
        stock("GOOG", "Alphabet Inc. Class C", "NASDAQ"),
        stock("MSFT", "Microsoft Corporation", "NASDAQ"),
        stock("AMZN", "Amazon.com, Inc.", "NASDAQ"),
        stock("META", "Meta Platforms, Inc.", "NASDAQ"),
        stock("TSLA", "Tesla, Inc.", "NASDAQ"),
        stock("AMD", "Advanced Micro Devices, Inc.", "NASDAQ"),
        stock("NOW", "ServiceNow, Inc.", "NYSE"),
        match("SPY", "SPDR S&P 500 ETF Trust", "NYSE Arca", "ETF"),
        match("QQQ", "Invesco QQQ Trust", "NASDAQ", "ETF"),
        match("ES=F", "E-mini S&P 500 Futures", "CME", "Futures"),
        match("NQ=F", "E-mini Nasdaq 100 Futures", "CME", "Futures"),
        match("MES=F", "Micro E-mini S&P 500 Futures", "CME", "Futures"),
        match("MNQ=F", "Micro E-mini Nasdaq 100 Futures", "CME", "Futures"),
        match("YM=F", "E-mini Dow Futures", "CBOT", "Futures"),
        match("RTY=F", "E-mini Russell 2000 Futures", "CME", "Futures"),
        match("GC=F", "Gold Futures", "COMEX", "Futures"),
        match("CL=F", "Crude Oil Futures", "NYMEX", "Futures"),
        match("EURUSD=X", "Euro / U.S. Dollar", "FX", "Currency"),
        match("GBPUSD=X", "British Pound / U.S. Dollar", "FX", "Currency"),
        match("BTC-USD", "Bitcoin / U.S. Dollar", "Crypto", "Cryptocurrency"),
        match("ETH-USD", "Ethereum / U.S. Dollar", "Crypto", "Cryptocurrency"),
        match("^GSPC", "S&P 500 Index", "SP", "Index"),
        match("^NDX", "Nasdaq 100 Index", "NASDAQ", "Index"),
        match("^DJI", "Dow Jones Industrial Average", "DJ", "Index"),
    ]

    /// Yahoo's suffixes hidden the way TradingView writes them: `ES=F` is `ES1!`.
    static func ticker(_ symbol: String) -> String {
        if symbol.hasSuffix("=F") { return symbol.dropLast(2) + "1!" }
        if symbol.hasSuffix("=X") { return String(symbol.dropLast(2)) }
        if symbol.hasPrefix("^") { return String(symbol.dropFirst()) }
        if symbol.hasSuffix("-USD") { return symbol.replacingOccurrences(of: "-", with: "") }
        return symbol
    }

    /// US stocks and funds have a pre-market and after-hours; futures, currencies, crypto,
    /// indices and listings abroad (`ASML.AS`) are left unshaded.
    static func hasExtendedHours(_ symbol: String) -> Bool {
        !symbol.contains("=") && !symbol.hasPrefix("^") && !symbol.hasSuffix("-USD")
            && !symbol.contains(".")
    }

    /// Names of searched symbols are remembered, so the watchlist can show them later.
    static func name(_ symbol: String, defaults: UserDefaults = .standard) -> String {
        popular.first { $0.symbol == symbol }?.name
            ?? defaults.string(forKey: "name.\(symbol)") ?? ""
    }

    static func exchange(_ symbol: String, defaults: UserDefaults = .standard) -> String {
        popular.first { $0.symbol == symbol }?.exchange
            ?? defaults.string(forKey: "exchange.\(symbol)") ?? ""
    }

    static func remember(_ match: SymbolMatch, defaults: UserDefaults = .standard) {
        if !match.name.isEmpty { defaults.set(match.name, forKey: "name.\(match.symbol)") }
        if !match.exchange.isEmpty {
            defaults.set(match.exchange, forKey: "exchange.\(match.symbol)")
        }
    }

    private static func stock(_ symbol: String, _ name: String, _ exchange: String) -> SymbolMatch {
        match(symbol, name, exchange, "Equity")
    }

    private static func match(
        _ symbol: String, _ name: String, _ exchange: String, _ kind: String
    ) -> SymbolMatch {
        SymbolMatch(symbol: symbol, name: name, exchange: exchange, kind: kind)
    }
}
