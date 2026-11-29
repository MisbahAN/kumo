import SwiftUI

@main
struct KumoApp: App {
    @State private var backend = Backend()
    @AppStorage(AppPaths.repoKey) private var repoPath = AppPaths.defaultRepo

    var body: some Scene {
        Window("kumo", id: "main") {
            MainView(status: backend.state.summary)
                // Light mode only for now.
                .preferredColorScheme(.light)
                .task {
                    await backend.start(repo: URL(filePath: repoPath), database: AppPaths.database)
                }
                .onReceive(
                    NotificationCenter.default.publisher(
                        for: NSApplication.willTerminateNotification)
                ) { _ in
                    backend.stop()
                }
        }
        .defaultSize(width: 1280, height: 800)
        .commands { PaneCommands() }

        Settings {
            SettingsView(backend: backend)
                .preferredColorScheme(.light)
        }
    }
}
