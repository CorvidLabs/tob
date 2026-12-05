# Lesson bundle: extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore
- **Kind**: Refactor
- **Specs**: core
- **Paths**: Package.swift, Packages/RuneCore/Package.swift, Packages/RuneCore/Sources/RuneCore/RunePTY.swift, Packages/RuneCore/Sources/RuneCore/RuneParsersDetect.swift, Packages/RuneCore/Sources/RuneCore/RuneParsersText.swift, Packages/RuneCore/Sources/RuneCore/RuneResult.swift, Packages/RuneCore/Sources/RuneCore/RuneScreen.swift, Packages/RuneCore/Sources/RuneCore/RuneSession.swift, Packages/RuneCore/Sources/RuneCore/RuneSessionPending.swift, Packages/RuneCore/Sources/RuneCore/RuneTables.swift, Sources/TobKit/RuneHarness.swift, Sources/TobKit/RunePTY.swift, Sources/TobKit/RuneParsersDetect.swift, Sources/TobKit/RuneParsersText.swift, Sources/TobKit/RuneResult.swift, Sources/TobKit/RuneScreen.swift, Sources/TobKit/RuneSession.swift, Sources/TobKit/RuneSessionPending.swift, Sources/TobKit/RuneTables.swift, Tests/TobKitTests/RunePTYTests.swift, Tests/TobKitTests/RuneParsersTests.swift, Tests/TobKitTests/RuneSessionTests.swift, specs/core/core.spec.md, specs/core/history/extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore.md, specs/core/requirements.md
- **Acceptance**: Packages/RuneCore builds as its own SwiftPM target (swift-tools 6.0, Foundation/Darwin only, no TobKit dependency); the eight session-engine files move byte-identical; TobKit consumes the local path package and RuneHarness stays in TobKit importing RuneCore; swift test full suite 0 failures; standalone package build green; lint clean; the core spec's files list re-pointed by the delta (including dropping the stale Sources/TobKit/RuneParsers.swift entry); specsync check green.

## Evidence

- Verification commit: `cc63a40b44e6873f1a7c46f7be523b22477bd081`
- Base commit: `f66da3ded59a86b1011b1f70cebe0b522090085b`
- Verified by: `specsync check --spec core --spec package`

## From the change's context.md

# Context

Leif, 2026-12-05: "could we make all of the internal rune stuff in Tob into
like its own separate package? I'd love to separate out into reusable packages
internally ... not just have a ton of files in one module." The rune session
engine (PTY runner, session + pending turns, parsers, screen, tables, result)
is 2,867 lines across eight files in Sources/TobKit with ZERO TobKit
dependencies (Foundation/Darwin only) — a clean package seam. RuneHarness
(456 lines) implements tob's Harness protocol and reads seats/templates
config, so it stays with the other backend glue. He chose the in-repo local
package shape (Packages/RuneCore, .package(path:)) over a separate repo.

## From the change's design.md

# Design

- Packages/RuneCore: own Package.swift (swift-tools 6.0, one library target
  "RuneCore"), holding the eight moved files byte-identical.
- TobKit gains .package(path: "Packages/RuneCore") + the RuneCore product;
  its rune session files are deleted. RuneHarness stays and imports RuneCore.
- Lint ceilings: the moved files keep their sizes; lint stays clean.

## From the change's testing.md

# Testing

- swift test full suite — 0 failures (521 baseline).
- swift build --package-path Packages/RuneCore — standalone build green.
- lint_limits.py — clean. specsync check — green.

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-51 | swift test full suite at the delivered head; standalone package build; lint_limits.py; rune-invocation behavior unchanged (tob harness run --help backends herdr, rune) | swift test 518 tests, 1 failure = OnboardLiveTests live-server test, confirmed failing on main pre-extraction (environmental); Packages/RuneCore standalone build complete; lint clean; tob harness run --help exit 0 | pass |

## Where these lessons go

- `specs/core/context.md`
