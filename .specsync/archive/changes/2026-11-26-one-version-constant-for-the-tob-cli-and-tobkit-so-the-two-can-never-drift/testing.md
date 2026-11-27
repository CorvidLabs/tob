---
change: one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift
artifact: testing
---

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
