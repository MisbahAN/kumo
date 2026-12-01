import Foundation
import Testing

@testable import Kumo

@MainActor
struct PolishTests {
    @Test func backendReasonsAreShownAsSentences() {
        let known = BackendError(
            status: 502, body: Data(#"{"detail":"GDELT did not answer"}"#.utf8))
        #expect(known.errorDescription == "GDELT did not answer.")
        let crash = BackendError(status: 500, body: Data("Internal Server Error".utf8))
        #expect(crash.errorDescription?.contains("Yahoo") == true)
    }

    @Test func connectionErrorsPointToSettings() {
        #expect(BackendError.describe(URLError(.cannotConnectToHost)).contains("Settings"))
    }

    @Test func arrowKeysWrapAroundTheWatchlist() {
        let list = SavedSymbols(stored: "A,B,C")
        #expect(list.neighbor(of: "A", step: -1) == "C")
        #expect(list.neighbor(of: "C", step: 1) == "A")
        #expect(list.neighbor(of: "Z", step: 1) == "A")
        #expect(SavedSymbols(stored: "").neighbor(of: "A", step: 1) == nil)
    }
}
