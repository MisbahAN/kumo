import Foundation

/// A failed request in words a person can act on.
nonisolated struct BackendError: LocalizedError, Equatable {
    let status: Int
    /// What the backend said, when it gave a reason.
    let detail: String?

    init(status: Int, body: Data) {
        struct Reply: Decodable { let detail: String }
        self.status = status
        detail = (try? JSONDecoder().decode(Reply.self, from: body))?.detail
    }

    var errorDescription: String? {
        if let detail { return detail.prefix(1).uppercased() + detail.dropFirst() + "." }
        return status == 500
            ? "The data could not be fetched. Yahoo may be busy, or the symbol unknown."
            : "The backend refused the request (\(status))."
    }

    /// Connection problems, which the system words badly.
    static func describe(_ error: any Error) -> String {
        switch (error as? URLError)?.code {
        case .cannotConnectToHost, .networkConnectionLost:
            "The backend is not responding. Restart it in Settings."
        case .timedOut: "That took too long. Try again."
        case .notConnectedToInternet: "You are offline."
        default: error.localizedDescription
        }
    }
}
