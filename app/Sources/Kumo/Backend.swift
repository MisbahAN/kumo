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
    }

    private(set) var state = State.stopped
    private var process: Process?

    func start(repo: URL, database: URL) async {
        guard process == nil else { return }
        state = .starting
        do {
            let output = try launch(repo: repo, database: database)
            // Keep reading after the handshake: a full pipe would stall the server's logging.
            for try await line in output.bytes.lines {
                guard case .starting = state else { continue }
                let handshake = try JSONDecoder().decode(Handshake.self, from: Data(line.utf8))
                let client = BackendClient(handshake: handshake)
                try await waitUntilHealthy(client)
                state = .running(client)
            }
            if process != nil { fail("Backend exited. Run it in Terminal to see why.") }
        } catch {
            if process != nil { fail(error.localizedDescription) }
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

    private func launch(repo: URL, database: URL) throws -> FileHandle {
        try FileManager.default.createDirectory(
            at: database.deletingLastPathComponent(), withIntermediateDirectories: true)
        // Apps opened from Finder don't get the shell's PATH.
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidates = ["\(home)/.local/bin/uv", "/opt/homebrew/bin/uv", "/usr/local/bin/uv"]
        guard let uv = candidates.first(where: FileManager.default.isExecutableFile) else {
            throw CocoaError(
                .fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "uv is not installed."])
        }
        let pipe = Pipe()
        let process = Process()
        process.executableURL = URL(filePath: uv)
        process.arguments = ["run", "python", "-m", "kumo", "serve", "--db", database.path]
        process.currentDirectoryURL = repo.appending(path: "backend")
        process.standardOutput = pipe
        try process.run()
        self.process = process
        return pipe.fileHandleForReading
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
