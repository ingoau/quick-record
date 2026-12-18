// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "QuickRecord",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "Core"),
        .executableTarget(name: "QuickRecord", dependencies: ["Core"], path: "Sources/App"),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
        .testTarget(name: "AppTests", dependencies: ["QuickRecord"])
    ]
)
