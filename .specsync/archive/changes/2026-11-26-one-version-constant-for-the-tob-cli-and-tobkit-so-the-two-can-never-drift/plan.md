---
change: one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift
artifact: plan
---

# Plan

## Approach

- `Sources/TobKit/TobKit.swift`: add `public static let version = "0.3.1"`
  (the single source of truth); change the instance property to
  `public var version: String { Self.version }` (the public API and all
  existing call sites keep working unchanged).
- `Sources/tob/Tob.swift`: `CommandConfiguration(version: TobKit.version)`
  — the literal is deleted.
- Test update in `Tests/TobKitTests/TobCommandTests.swift`: the existing
  version test now asserts `Tob.configuration.version ==
  TobKit().version == TobKit.version` (one constant) and pins the current
  value `0.3.1`. A new assertion cannot exist before the static is added,
  so the test fails (does not compile) without the change and passes with
  it.

## Out of scope

- The release/bump process itself (who edits the constant on a release).
- README's "Version 0.3.1." header — it documents the shipped release and
  stays where it is.
- `tob env` output formatting.

## Steps

1. Static constant + instance accessor in TobKit.swift.
2. CLI `version:` reads the constant.
3. Update the version test (equality + 0.3.1 pin).
4. `swift build && swift test`; `fledge run fmt/test/lint`; changelog entry.

## Risks

- None expected: the instance property stays public with the same type, so
  no call site changes. The only behavioural surface is `tob --version` /
  `tob env`, which print the same string.

## Constraints consulted

- TOB-7 (Swift first) — a constant in the existing Swift package, no tooling.
- The 0.3.0 drift finding recorded in the existing test's doc comment.
