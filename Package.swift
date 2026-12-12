// swift-tools-version: 6.0
//
// tob — CorvidLabs/tob, a local-first agent CLI.
// macOS 15 is the release platform. Linux builds the same package; Scribe,
// Plugin and AppState stay macOS-only because they use OSAllocatedUnfairLock.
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
//   - Obsidian vault notes                       (~/vault)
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
        // Leif's packages and their transitive deps, all by HTTPS URL (Leif, 2026-11-21:
        // never local path deps), each pinned to an exact tag (Leif: tagged versions only).
        // swift-log (via Scribe) and Cache (via AppState) are listed here so SwiftPM fetches
        // them over HTTPS too, at the same exact tag; every repo is public, so a build needs
        // no GitHub SSH key and CI does no insteadOf rewriting.
        .package(url: "https://github.com/0xLeif/AppState.git", exact: "3.1.0"),
        .package(url: "https://github.com/0xLeif/Scribe.git", exact: "3.1.0"),
        .package(url: "https://github.com/0xLeif/Plugin.git", exact: "3.0.0"),
        .package(url: "https://github.com/apple/swift-log.git", exact: "1.17.2"),
        .package(url: "https://github.com/0xLeif/Cache.git", exact: "2.1.3"),
        .package(url: "https://github.com/apple/swift-argument-parser.git", exact: "1.8.2"),
        // Linux has no CryptoKit module. swift-crypto supplies the same SHA256
        // API under `import Crypto`. macOS keeps the system CryptoKit.
        .package(url: "https://github.com/apple/swift-crypto.git", exact: "4.5.2"),
        // The rune session engine lives in-repo as a local package (Leif,
        // 2026-12-05: "separate out into reusable packages internally"). This
        // is not a fetched path dependency — it ships inside this repo, so the
        // 2026-11-21 "never local path deps" rule (about fetched externals)
        // does not apply.
        .package(path: "Packages/RuneCore")
    ],
    targets: [
        .target(
            name: "TobKit",
            dependencies: [
                .product(name: "RuneCore", package: "RuneCore"),
                // Scribe, Plugin and AppState call OSAllocatedUnfairLock, which
                // is Apple-only. Linux builds the rest of the suite without them.
                .product(name: "AppState", package: "AppState", condition: .when(platforms: [.macOS])),
                .product(name: "Scribe", package: "Scribe", condition: .when(platforms: [.macOS])),
                .product(name: "Plugin", package: "Plugin", condition: .when(platforms: [.macOS])),
                .product(name: "Logging", package: "swift-log"),
                .product(name: "Crypto", package: "swift-crypto", condition: .when(platforms: [.linux])),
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
        // The second-process persistence proof (REQ-core-54): a tiny helper
        // executable the tests spawn as a DIFFERENT process — it spawns a
        // session through the daemon socket and exits; the test then verifies
        // the session is still live from the test process's side, proving the
        // daemon (not the caller) owns the session.
        .executableTarget(
            name: "tob-daemon-status-helper",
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
