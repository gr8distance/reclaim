// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Reclaim",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "ReclaimShared",
            path: "Sources/ReclaimShared"
        ),
        .executableTarget(
            name: "ReclaimDaemon",
            dependencies: ["ReclaimShared"],
            path: "Sources/ReclaimDaemon"
        ),
        .executableTarget(
            name: "Reclaim",
            dependencies: ["ReclaimShared"],
            path: "Sources/Reclaim"
        ),
    ]
)
