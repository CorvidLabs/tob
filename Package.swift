// swift-tools-version: 6.0
//
// LocalTools — a Swift CLI called `tob` for Tob's Mac (M5 Ultra, 512 GB RAM).
//
// Dogfoods the Swift packages already on this machine:
//   - AppState        (../AppState)
//   - Scribe          (../CorvidLabs/scribe-swift6)
//   - Plugin          (../CorvidLabs/plugin-swift6)
//
// And shells out to the native CorvidLabs binaries already installed:
//   - chough  (~/.local/bin/chough)
//   - specsync (/opt/homebrew/bin/specsync)
//
// Plus direct read/write of:
//   - Human Intent (HI) markdown criterion files  (*/hi/)
//   - Obsidian vault notes                       (~/Private/notes)
import PackageDescription

let package = Package(
    name: "LocalTools",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "TobKit", targets: ["TobKit"]),
        .executable(name: "tob", targets: ["tob"])
    ],
    dependencies: [
        // Remote Swift packages (tags) — reproducible on CI and other machines.
        // Local dogfooding: point these back at ../AppState etc. for live edits.
        .package(url: "https://github.com/0xLeif/AppState.git", from: "3.1.0"),
        .package(url: "https://github.com/0xLeif/Scribe.git", from: "3.0.0"),
        .package(url: "https://github.com/0xLeif/Plugin.git", from: "3.0.0"),
        // Swift CLI parsing.
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.3.0")
    ],
    targets: [
        .target(
            name: "TobKit",
            dependencies: [
                .product(name: "AppState", package: "AppState"),
                .product(name: "Scribe", package: "Scribe"),
                .product(name: "Plugin", package: "Plugin"),
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .executableTarget(
            name: "tob",
            dependencies: ["TobKit"],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        )
    ],
    swiftLanguageModes: [.v6]
)
