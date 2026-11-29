import Foundation
import Testing

@testable import Kumo

@MainActor
struct BackendTests {
    @Test func launchFailureIsReported() async {
        let backend = Backend()
        let missing = URL.temporaryDirectory.appending(path: UUID().uuidString)
        await backend.start(repo: missing, database: missing.appending(path: "candles.sqlite"))
        guard case .failed = backend.state else {
            Issue.record("expected failed, got \(backend.state.summary)")
            return
        }
    }
}
