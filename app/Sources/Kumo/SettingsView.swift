import SwiftUI

enum AppPaths {
    static let repoKey = "repoPath"
    static let defaultRepo = URL.homeDirectory.appending(path: "Desktop/GitHub/kumo").path
    static let database = URL.applicationSupportDirectory.appending(path: "kumo/candles.sqlite")
}

struct SettingsView: View {
    let backend: Backend
    let dataSaver: DataSaver
    let saveData: () async -> Void

    @AppStorage(DataSaver.lastSavedKey) private var lastSaved = 0.0

    @AppStorage(AppPaths.repoKey) private var repoPath = AppPaths.defaultRepo
    @State private var isChoosingRepo = false

    var body: some View {
        Form {
            LabeledContent("Repository") {
                Text(repoPath).textSelection(.enabled)
                Button("Choose…") { isChoosingRepo = true }
            }
            LabeledContent("Database") {
                Text(AppPaths.database.path).textSelection(.enabled)
            }
            LabeledContent("Price history") {
                Text(savedSummary)
                Button("Save Now") { Task { await saveData() } }
                    .disabled(dataSaver.isSaving)
            }
            LabeledContent("Backend") {
                Text(backend.state.summary)
                Button("Restart") { restart() }
            }
        }
        .formStyle(.grouped)
        .frame(width: 560)
        .fileImporter(isPresented: $isChoosingRepo, allowedContentTypes: [.folder]) { result in
            guard case .success(let url) = result else { return }
            repoPath = url.path
            restart()
        }
    }

    private var savedSummary: String {
        if dataSaver.isSaving { return "Saving watchlist…" }
        if dataSaver.failed { return "Last save had errors" }
        guard lastSaved > 0 else { return "Not saved yet" }
        let date = Date(timeIntervalSince1970: lastSaved)
        return "Saved \(date.formatted(date: .abbreviated, time: .shortened))"
    }

    private func restart() {
        backend.stop()
        Task {
            await backend.start(repo: URL(filePath: repoPath), database: AppPaths.database)
        }
    }
}
