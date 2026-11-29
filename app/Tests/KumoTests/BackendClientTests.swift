import Foundation
import Testing

@testable import Kumo

struct BackendClientTests {
    @Test func decodesHandshakeLine() throws {
        let line = #"{"port": 51234, "token": "abc-_123"}"#
        let handshake = try JSONDecoder().decode(Handshake.self, from: Data(line.utf8))
        #expect(handshake == Handshake(port: 51234, token: "abc-_123"))
    }

    @Test func requestTargetsLoopbackWithToken() throws {
        let client = BackendClient(handshake: Handshake(port: 51234, token: "secret"))
        let request = try client.request("/health")
        #expect(request.url?.absoluteString == "http://127.0.0.1:51234/health")
        #expect(request.value(forHTTPHeaderField: "X-Kumo-Token") == "secret")
    }
}
