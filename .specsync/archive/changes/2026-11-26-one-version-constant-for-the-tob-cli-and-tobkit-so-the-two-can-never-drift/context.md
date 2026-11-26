---
change: one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift
artifact: context
---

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
