// swift-tools-version: 6.0
//
// LocalTools — a Swift CLI called `tob` for Tob's Mac (M5 Ultra, 512 GB RAM).
//
// Dogfoods Leif's Swift packages, fetched over SSH (git@github.com):
//   - AppState        (git@github.com:0xLeif/AppState.git)
//   - Scribe          (git@github.com:0xLeif/Scribe.git)
//   - Plugin          (git@github.com:0xLeif/Plugin.git)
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
        // Leif's packages and their transitive deps, all by SSH URL (Leif, 2026-11-21:
        // never local path deps). swift-log (via Scribe) and Cache (via AppState) are
        // listed here so SwiftPM fetches them over SSH too; CI also maps HTTPS to SSH.
        .package(url: "git@github.com:0xLeif/AppState.git", from: "3.1.0"),
        .package(url: "git@github.com:0xLeif/Scribe.git", from: "3.0.0"),
        .package(url: "git@github.com:0xLeif/Plugin.git", from: "3.0.0"),
        .package(url: "git@github.com:apple/swift-log.git", from: "1.17.2"),
        .package(url: "git@github.com:0xLeif/Cache.git", from: "2.1.3"),
        .package(url: "git@github.com:apple/swift-argument-parser.git", from: "1.3.0")
    ],
    targets: [
        .target(
            name: "TobKit",
            dependencies: [
                .product(name: "AppState", package: "AppState"),
                .product(name: "Scribe", package: "Scribe"),
                .product(name: "Plugin", package: "Plugin"),
                .product(name: "Logging", package: "swift-log"),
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
        ),
        .testTarget(
            name: "TobKitTests",
            dependencies: ["TobKit"],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        )
    ],
    swiftLanguageModes: [.v6]
)
