import Foundation

/// The first line `kumo serve` prints.
nonisolated struct Handshake: Decodable, Equatable {
    let port: Int
    let token: String
}

nonisolated struct BackendClient {
    let handshake: Handshake

    func request(_ path: String) throws -> URLRequest {
        var components = URLComponents()
        components.scheme = "http"
        components.host = "127.0.0.1"
        components.port = handshake.port
        components.path = path
        guard let url = components.url else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.setValue(handshake.token, forHTTPHeaderField: "X-Kumo-Token")
        return request
    }

    func checkHealth() async throws {
        let (_, response) = try await URLSession.shared.data(for: request("/health"))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
    }
}
