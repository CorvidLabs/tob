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
        // Local Swift packages — dogfood what's already on this Mac.
        // CI checks these out as siblings (see .github/workflows/ci.yml).
        .package(path: "../AppState"),
        .package(path: "../CorvidLabs/scribe-swift6"),
        .package(path: "../CorvidLabs/plugin-swift6"),
        // swift-log is a transitive dep of Scribe fetched over HTTPS, which the
        // CI runner cannot clone. Check it out as a sibling and use a local path
        // dep so SPM never fetches it remotely.
        .package(path: "../swift-log"),
        // Cache is a transitive dep of AppState fetched over HTTPS (same runner
        // limitation). Check it out as a sibling and use a local path dep.
        .package(path: "../Cache"),
        // Swift CLI parsing (SSH URL: runner reaches github.com over SSH, but
        // SPM's HTTPS fetch of this dep fails on the runner).
        .package(url: "git@github.com:apple/swift-argument-parser.git", from: "1.3.0")
    ],
    targets: [
        .target(
            name: "TobKit",
            dependencies: [
                .product(name: "AppState", package: "AppState"),
                .product(name: "Scribe", package: "scribe-swift6"),
                .product(name: "Plugin", package: "plugin-swift6"),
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
