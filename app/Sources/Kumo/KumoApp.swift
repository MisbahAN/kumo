import SwiftUI

@main
struct KumoApp: App {
    @State private var backend = Backend()
    @State private var dataSaver = DataSaver()
    @AppStorage(SavedSymbols.key) private var watchlist = SavedSymbols.defaults
    @AppStorage(AppPaths.repoKey) private var repoPath = AppPaths.defaultRepo

    var body: some Scene {
        Window("kumo", id: "main") {
            MainView(backend: backend)
                // Light mode only for now.
                .preferredColorScheme(.light)
                .task {
                    await backend.start(repo: URL(filePath: repoPath), database: AppPaths.database)
                }
                // Checked hourly, saved when the last save is old enough.
                .task {
                    while !Task.isCancelled {
                        let last = UserDefaults.standard.double(forKey: DataSaver.lastSavedKey)
                        if DataSaver.isDue(lastSaved: last, now: .now) { await saveData() }
                        try? await Task.sleep(for: .seconds(3_600))
                    }
                }
                .onReceive(
                    NotificationCenter.default.publisher(
                        for: NSApplication.willTerminateNotification)
                ) { _ in
                    backend.stop()
                }
        }
        .defaultSize(width: 1280, height: 800)
        .commands {
            PaneCommands()
            ChartCommands()
        }

        Settings {
            SettingsView(backend: backend, dataSaver: dataSaver) { await saveData() }
                .preferredColorScheme(.light)
        }
    }

    private func saveData() async {
        await dataSaver.save(
            repo: URL(filePath: repoPath), database: AppPaths.database,
            symbols: SavedSymbols(stored: watchlist).symbols)
    }
}
