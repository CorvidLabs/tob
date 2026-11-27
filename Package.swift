// swift-tools-version: 6.0
//
// tob — Tob's Swift CLI for this Mac (M5 Ultra, 512 GB RAM). GitHub: 0xLeif/tob.
//
// Dependencies are Leif's Swift packages (AppState/Scribe/Plugin/Cache, all public
// on GitHub) and Apple's swift-log. Fetched over HTTPS so a stranger without a
// GitHub SSH key can build (Leif's 2026-11-27 decision: HTTPS for tob's deps —
// an explicit public-repo exception to the SSH-URLs rule; other repos stay SSH).
//   - AppState        (https://github.com/0xLeif/AppState)
//   - Scribe          (https://github.com/0xLeif/Scribe)
//   - Plugin          (https://github.com/0xLeif/Plugin)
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
    name: "Tob",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "TobKit", targets: ["TobKit"]),
        .executable(name: "tob", targets: ["tob"])
    ],
    dependencies: [
        // Leif's packages and their transitive deps, all by SSH URL (Leif, 2026-11-21:
        // never local path deps), each pinned to an exact tag (Leif: tagged versions only).
        // swift-log (via Scribe) and Cache (via AppState) are listed here so SwiftPM fetches
        // them over SSH too, at the same exact tag; CI also maps HTTPS to SSH.
        .package(url: "https://github.com/0xLeif/AppState.git", exact: "3.1.0"),
        .package(url: "https://github.com/0xLeif/Scribe.git", exact: "3.1.0"),
        .package(url: "https://github.com/0xLeif/Plugin.git", exact: "3.0.0"),
        .package(url: "https://github.com/apple/swift-log.git", exact: "1.17.2"),
        .package(url: "https://github.com/0xLeif/Cache.git", exact: "2.1.3"),
        .package(url: "https://github.com/apple/swift-argument-parser.git", exact: "1.8.2")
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
            dependencies: ["TobKit", "tob"],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        )
    ],
    swiftLanguageModes: [.v6]
)
