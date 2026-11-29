import SwiftUI

@main
struct KumoApp: App {
    var body: some Scene {
        Window("kumo", id: "main") {
            ContentUnavailableView("No chart yet", systemImage: "chart.xyaxis.line")
                .frame(minWidth: 800, minHeight: 500)
                // Light mode only for now.
                .preferredColorScheme(.light)
        }
    }
}
