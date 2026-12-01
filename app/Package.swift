// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Kumo",
    platforms: [.macOS(.v26)],
    targets: [
        .executableTarget(
            name: "Kumo",
            resources: [.copy("Resources")],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "KumoTests", dependencies: ["Kumo"]),
    ]
)
