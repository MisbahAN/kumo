import SwiftUI

enum AppPaths {
    static let repoKey = "repoPath"
    static let defaultRepo = URL.homeDirectory.appending(path: "Desktop/GitHub/kumo").path
    static let database = URL.applicationSupportDirectory.appending(path: "kumo/candles.sqlite")
}

struct SettingsView: View {
    let backend: Backend

    @AppStorage(AppPaths.repoKey) private var repoPath = AppPaths.defaultRepo
    @State private var isChoosingRepo = false
    @AppStorage(CandleColors.key) private var colors = CandleColors.blueBlack

    var body: some View {
        Form {
            Picker("Candles", selection: $colors) {
                ForEach(CandleColors.allCases) { Text($0.rawValue) }
            }
            LabeledContent("Repository") {
                Text(repoPath).textSelection(.enabled)
                Button("Choose…") { isChoosingRepo = true }
            }
            LabeledContent("Database") {
                Text(AppPaths.database.path).textSelection(.enabled)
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

    private func restart() {
        backend.stop()
        Task {
            await backend.start(repo: URL(filePath: repoPath), database: AppPaths.database)
        }
    }
}
