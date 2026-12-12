// swift-tools-version: 6.0
//
// RuneCore — the rune session engine, extracted from TobKit (tob#REQ-core-51).
//
// A local SwiftPM package: the PTY runner, session and pending-turn state,
// the text and prompt-detect parsers, the screen renderer, the tables, and
// the result types. Foundation/Darwin only — no TobKit dependency.
// RuneHarness, the Harness-trait adapter that reads tob's seats and
// templates configuration, stays in TobKit.
import PackageDescription

let package = Package(
    name: "RuneCore",
    products: [
        .library(name: "RuneCore", targets: ["RuneCore"])
    ],
    targets: [
        .target(
            name: "RuneCore",
            linkerSettings: [
                // forkpty lives in libutil on Linux and in libc on Darwin.
                .linkedLibrary("util", .when(platforms: [.linux]))
            ]
        )
    ]
)
