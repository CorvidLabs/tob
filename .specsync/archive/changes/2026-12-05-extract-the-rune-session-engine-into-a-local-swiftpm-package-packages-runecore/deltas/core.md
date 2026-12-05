## Added

### REQUIREMENT REQ-core-51

The rune session engine SHALL live in its own local SwiftPM package,
`Packages/RuneCore` (one library target, swift-tools 6.0, depending only on
Foundation/Darwin), holding the PTY runner, the session and pending-turn
state, the text and prompt-detect parsers, the screen renderer, the tables,
and the result types, moved byte-identical from Sources/TobKit. The TobKit
target SHALL consume the package by path (`.package(path:)`) and `RuneHarness`
SHALL stay in TobKit — it is the Harness-trait adapter that reads tob's seats
and templates configuration, symmetric with `HerdrHarness`. The extraction
SHALL change no public symbol, no behavior, and no CLI surface. (Leif,
2026-12-05: "make all of the internal rune stuff in Tob into like its own
separate package ... reusable packages internally".)

Acceptance Criteria:
- `swift build --package-path Packages/RuneCore` succeeds standalone.
- Full `swift test`: 0 failures (521-test baseline or better).
- `python3 tools/lint_limits.py` exits 0.
- `tob agent`/`tob harness` rune invocations are byte-identical to the
  pre-extraction binary's behavior.
- The core spec's files list names the moved files at their new paths and no
  longer lists the old Sources/TobKit rune session paths (the stale
  `Sources/TobKit/RuneParsers.swift` entry from before #80's split is dropped).

## Modified

- (none)

## Removed

- (none)
