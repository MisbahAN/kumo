import SwiftUI

@main
struct KumoApp: App {
    @State private var backend = Backend()

    var body: some Scene {
        Window("kumo", id: "main") {
            MainView(status: status)
                // Light mode only for now.
                .preferredColorScheme(.light)
                .task {
                    await backend.start(
                        repo: .homeDirectory.appending(path: "Desktop/GitHub/kumo"),
                        database: .applicationSupportDirectory.appending(
                            path: "kumo/candles.sqlite"))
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
    }

    private var status: String {
        switch backend.state {
        case .stopped: "Backend stopped"
        case .starting: "Starting backend…"
        case .running: "Backend running"
        case .failed(let message): message
        }
    }
}
