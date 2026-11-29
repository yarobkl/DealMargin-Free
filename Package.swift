// swift-tools-version: 5.9
import PackageDescription

// Model/calculation regression tests only. The app itself is still built by its Xcode project.
let package = Package(
    name: "DealMarginCoreTests",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(
            name: "DealMarginFree",
            path: "DealMarginFree",
            exclude: ["App", "ARCHITECTURE.md", "Assets.xcassets", "DealMarginFree", "DealMarginFree.xcodeproj", "Utilities", "Views"],
            sources: ["Models", "Services"]
        ),
        .testTarget(name: "DealMarginFreeTests", dependencies: ["DealMarginFree"], path: "DealMarginFreeTests")
    ]
)
