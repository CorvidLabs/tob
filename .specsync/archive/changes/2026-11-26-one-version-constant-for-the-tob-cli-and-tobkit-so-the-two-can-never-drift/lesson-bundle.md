# Lesson bundle: one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: One version constant for the tob CLI and TobKit, so the two can never drift
- **Kind**: Feature
- **Specs**: core
- **Paths**: <redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift, Sources/TobKit/TobKit.swift, Tests/TobKitTests/TobCommandTests.swift
- **Acceptance**: A single shared constant holds the version: 'TobKit.version' (public static) is the one source; the CLI's CommandConfiguration version, the instance 'TobKit().version', and 'tob env' output all read it. The test asserts Tob.configuration.version == TobKit().version == TobKit.version and pins the current value 0.3.1 (the test cannot compile before the shared constant exists, so it fails without the change). 'tob --version' still prints 0.3.1; 'tob env' still prints 'v0.3.1'.

## Evidence

- Verification commit: `62ae1e7e487deb23e53ead3b06813844786d95b9`
- Base commit: `ac9531443d6f44a05a87b5b08ccda86ec58ddf75`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

The version string is maintained in two places that can drift:

- `Sources/tob/Tob.swift:17` — `version: "0.3.1"` in the CLI's
  `CommandConfiguration` (`tob --version`).
- `Sources/TobKit/TobKit.swift:13` — `public let version = "0.3.1"` (printed
  by `tob env` as `… v0.3.1`).

They drifted before (the 0.3.0 finding: CLI 0.3.0 vs TobKit 0.2.0), and today
a hand-written test
(`testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch`) is the
only thing holding them together. A future bump must touch both literals; a
single constant makes drift structurally impossible.

Record note: `affected_paths` stores the CLI source file redacted
(`<redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift`);
the real path is `Sources/tob/Tob.swift` (host-name collision,
seats-harness option-1 precedent).

## From the change's testing.md

# Testing

`Tests/TobKitTests/TobCommandTests.swift`, replacing the body of the
existing version test (same name and intent, stronger assertion):

- `Tob.configuration.version == "0.3.1"` (the shipped value is pinned).
- `TobKit().version == TobKit.version` (the public instance property reads
  the constant).
- `Tob.configuration.version == TobKit.version` (CLI and kit share one
  source).

Before the change the test references a `TobKit.version` static that does
not exist, so the test target fails to build — the test fails without the
change and passes with it. Old input: `tob --version` and `tob env` print
the same strings as today (0.3.1), covered by the pin and by the unchanged
`env` rendering.

Whole-package: `swift build && swift test` stays green.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-1 (single shared version constant) | `swift test` (full suite): `Executed 144 tests, with 0 failures` — exit 0; `swift build` exit 0. `grep -rn '0\.3\.1' Sources/` shows exactly one version literal left, the new shared `public static let version = "0.3.1"` in the TobKit target; the CLI's `CommandConfiguration` reads `TobKit.version`. `testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch` now asserts `Tob.configuration.version`, `TobKit().version` and `TobKit.version` are all equal and all pinned to `0.3.1` (old input: the first two assertions were kept). `tob env` prints through the instance accessor, unchanged. |

## Where these lessons go

- `specs/core/context.md`
