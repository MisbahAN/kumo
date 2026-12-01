import Foundation
import Observation

/// Runs the Python backend as a child process for as long as the app is open.
@Observable
final class Backend {
    enum State {
        case stopped
        case starting
        case running(BackendClient)
        case failed(String)

        var summary: String {
            switch self {
            case .stopped: "Backend stopped"
            case .starting: "Starting backend…"
            case .running: "Backend running"
            case .failed(let message): message
            }
        }
    }

    private(set) var state = State.stopped
    private var process: Process?

    func start(repo: URL, database: URL) async {
        guard process == nil else { return }
        state = .starting
        let launched: Process
        let output: FileHandle
        do {
            (launched, output) = try launch(repo: repo, database: database)
        } catch {
            return fail(error.localizedDescription)
        }
        process = launched
        // `process !== launched` below means stopped or restarted: this run no longer owns state.
        do {
            // Keep reading after the handshake: a full pipe would stall the server's logging.
            for try await line in output.bytes.lines {
                guard process === launched, case .starting = state else { continue }
                let handshake = try JSONDecoder().decode(Handshake.self, from: Data(line.utf8))
                let client = BackendClient(handshake: handshake)
                try await waitUntilHealthy(client)
                if process === launched { state = .running(client) }
            }
            if process === launched { fail("Backend exited. Run it in Terminal to see why.") }
        } catch {
            if process === launched { fail(error.localizedDescription) }
        }
    }

    func stop() {
        process?.terminate()
        process = nil
        state = .stopped
    }

    private func fail(_ message: String) {
        stop()
        state = .failed(message)
    }

    // Apps opened from Finder don't get the shell's PATH.
    static func uvPath() -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return ["\(home)/.local/bin/uv", "/opt/homebrew/bin/uv", "/usr/local/bin/uv"]
            .first(where: FileManager.default.isExecutableFile)
    }

    private func launch(repo: URL, database: URL) throws -> (Process, FileHandle) {
        try FileManager.default.createDirectory(
            at: database.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let uv = Self.uvPath() else {
            throw CocoaError(
                .fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "uv is not installed."])
        }
        let pipe = Pipe()
        let process = Process()
        process.executableURL = URL(filePath: uv)
        process.arguments = [
            "run", "python", "-m", "kumo", "serve", "--db", database.path, "--exit-on-stdin-close",
        ]
        process.currentDirectoryURL = repo.appending(path: "backend")
        process.standardOutput = pipe
        // Never written to: it closes when the app dies, which stops the backend.
        process.standardInput = Pipe()
        try process.run()
        return (process, pipe.fileHandleForReading)
    }

    // The port is bound before the handshake is printed, but not yet listening.
    private func waitUntilHealthy(_ client: BackendClient) async throws {
        for _ in 1..<50 {
            if (try? await client.checkHealth()) != nil { return }
            try await Task.sleep(for: .milliseconds(200))
        }
        try await client.checkHealth()
    }
}
