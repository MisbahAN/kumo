import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// What `/backtest` returns.
nonisolated struct Backtest: Decodable, Equatable {
    struct Trade: Decodable, Equatable {
        let direction: String
        let entryTs: Int
        let exitTs: Int
        let entry: Double
        let exit: Double
        let stop: Double
        let target: Double
        let size: Int
        let pnl: Double
        let r: Double
        let outOfSample: Bool
    }

    struct Point: Decodable, Equatable {
        let ts: Int
        let balance: Double
    }

    struct Summary: Decodable, Equatable {
        let trades: Int
        let winRate: Double?
        let averageR: Double?
        let expectancy: Double?
        let profitFactor: Double?
        let netPnl: Double
        let maxDrawdownPct: Double
        let equity: [Point]
    }

    let firstTs: Int?
    let lastTs: Int?
    let splitTs: Int?
    let inSample: Summary
    let outOfSample: Summary
    let trades: [Trade]
    let tooSmall: Int
    let balanceNeeded: Double?
    let stillOpen: Int
    let newsUnchecked: Bool

    static func decode(_ data: Data) throws -> Backtest {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(Backtest.self, from: data)
    }

    /// One row per trade, times in UTC.
    var csv: String {
        let header = "direction,entry_time,exit_time,entry,exit,stop,target,size,pnl,r,sample"
        let time = { (ts: Int) in
            Date(timeIntervalSince1970: TimeInterval(ts)).formatted(.iso8601)
        }
        let rows = trades.map { trade in
            [
                trade.direction == "up" ? "long" : "short", time(trade.entryTs),
                time(trade.exitTs), "\(trade.entry)", "\(trade.exit)", "\(trade.stop)",
                "\(trade.target)", "\(trade.size)", String(format: "%.2f", trade.pnl),
                String(format: "%.2f", trade.r), trade.outOfSample ? "out" : "in",
            ].joined(separator: ",")
        }
        return ([header] + rows).joined(separator: "\n") + "\n"
    }
}

/// How TJR gets in. Raw values are the API's.
nonisolated enum EntryModel: String, CaseIterable, Identifiable {
    case pullback = "ob_fvg_eq"
    case atBreak = "bos"

    static let key = "entryModel"

    var id: Self { self }
    var title: String { self == .pullback ? "On pullback" : "At the break" }
}

/// The settings sent with each run.
nonisolated struct BacktestSettings: Equatable {
    var balance: Double
    var riskPercent: Double
    var commission: Double
    var slippageTicks: Double
    var skipsNews: Bool
    var entry: EntryModel
    var rules = StrategyRules()

    var query: [URLQueryItem] {
        [
            URLQueryItem(name: "balance", value: "\(balance)"),
            URLQueryItem(name: "risk_pct", value: "\(riskPercent)"),
            URLQueryItem(name: "commission", value: "\(commission)"),
            URLQueryItem(name: "slippage_ticks", value: "\(slippageTicks)"),
            URLQueryItem(name: "skip_news", value: "\(skipsNews)"),
            URLQueryItem(name: "entry_model", value: entry.rawValue),
        ] + rules.query
    }
}

struct CSVFile: FileDocument {
    static let readableContentTypes = [UTType.commaSeparatedText]

    let text: String

    init(text: String) { self.text = text }

    init(configuration: ReadConfiguration) throws {
        text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
