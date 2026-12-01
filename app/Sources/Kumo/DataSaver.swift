import Foundation
import Observation

/// Keeps the cache growing: Yahoo forgets 1m and 5m bars, so they are saved while the app
/// is open, in a separate process that doesn't hold up the chart.
@Observable
final class DataSaver {
    static let lastSavedKey = "lastDataSave"
    static let interval: TimeInterval = 12 * 60 * 60

    private(set) var isSaving = false
    private(set) var failed = false

    static func isDue(lastSaved: Double, now: Date) -> Bool {
        now.timeIntervalSince1970 - lastSaved >= interval
    }

    static func arguments(database: URL, symbols: [String]) -> [String] {
        ["run", "python", "-m", "kumo", "top-up", "--db", database.path] + symbols
    }

    /// Records the time only when every symbol saved, so a failure is retried.
    func save(repo: URL, database: URL, symbols: [String]) async {
        guard !isSaving, !symbols.isEmpty, let uv = Backend.uvPath() else { return }
        isSaving = true
        defer { isSaving = false }
        let process = Process()
        process.executableURL = URL(filePath: uv)
        process.arguments = Self.arguments(database: database, symbols: symbols)
        process.currentDirectoryURL = repo.appending(path: "backend")
        let succeeded = await withCheckedContinuation { continuation in
            process.terminationHandler = {
                continuation.resume(returning: $0.terminationStatus == 0)
            }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                continuation.resume(returning: false)
            }
        }
        failed = !succeeded
        if succeeded {
            UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: Self.lastSavedKey)
        }
    }
}
