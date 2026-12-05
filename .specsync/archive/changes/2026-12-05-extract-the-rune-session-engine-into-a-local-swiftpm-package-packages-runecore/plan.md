---
change: extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore
artifact: plan
---

# Plan

## Approach

Pure code motion into a local SwiftPM package: create Packages/RuneCore,
git mv the eight session-engine files byte-identical, give TobKit a
.package(path:) dependency, delete the old copies, and re-point the core
spec's files list via the delta.

## Out of scope

Moving the Harness trait or RuneHarness; publishing to GitHub; any API or
behavior change; herdr code.

## Steps

1. Packages/RuneCore skeleton (Package.swift + Sources/RuneCore/).
2. git mv the eight files (RunePTY, RuneResult, RuneSession,
   RuneSessionPending, RuneParsersText, RuneParsersDetect, RuneScreen,
   RuneTables).
3. TobKit: path dependency + product; delete old files; RuneHarness imports
   RuneCore.
4. specs/core files list re-pointed by the delta (drops the stale
   Sources/TobKit/RuneParsers.swift entry from #80's split).
5. swift build; swift test; standalone package build; lint; specsync check.
6. Commit, push, PR.

## Risks

- Tests reaching moved types: import RuneCore where needed — no API changes.
- Path dependencies need no network; CI unchanged.

## Constraints Consulted

TOB-7; TOB-8; the file-ceiling lint; Leif's selections (local in-repo,
session engine only).
