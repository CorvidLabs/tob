# Lesson bundle: the-board-renderer-renders-tob-s-own-command-output-as-a-quest-board-tree-characters-status-glyphs-glanceable

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The board renderer renders tob's own command output as a quest board: tree characters, status glyphs, glanceable
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/BoardRenderer.swift, Sources/tob/Commands/Quest.swift, Tests/TobKitTests/BoardRendererTests.swift, Tests/TobKitTests/TobCommandTests.swift
- **Acceptance**: tob quest list, tob agent status and tob agents view render through one shared board renderer: tree characters (├──/└──), status glyphs (done ✅ / active 🟢 / waiting ⬜ / blocked ⛔), ANSI color only when the terminal supports it and never color-only; every existing output test still passes and the renderer has red-first pins for glyph choice, tree shape, and the no-color path

## Evidence

- Verification commit: `8113d2dc95a539ca4aa8b5c97944d02f6d25d771`
- Base commit: `f7efb459d7772343d3f715f9c16e600713844063`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

<!-- What led here: the problem, and how it was noticed. -->

<!-- What a session picking this up mid-flight needs to know: constraints,
     prior attempts, anything already ruled out. -->

# Context

- TOB-18 (merged intent, PR #135): the orchestrator's hand-rendered quest board — tree
  characters, status glyphs, worker/status per line, rebuilt fresh from the ledger — is
  the bar for tob's own terminal UI.
- Quest line: q-18-1 (this change, quest list) → q-18-3 (agent status/agents view) →
  q-18-4 (dashboard quests card).
- The renderer is TobKit-side so the dashboard and future commands share one vocabulary.

## From the change's testing.md

# Testing

# Testing

- Red-first pins in `Tests/TobKitTests/BoardRendererTests.swift` (REQ-core-board-1/2/3):
  glyph chosen per status; tree characters for nested + last-child rows; no-color output
  has no ANSI escapes; color flag adds escapes; determinism (two calls, identical bytes).
- Quest-list command pins: `tob quest list` output carries the tree + glyphs; existing
  quest-list tests updated to the new shape in this change (public contract: yes).
- Cases: `chough cases select --path Sources/TobKit/BoardRenderer.swift` binds the new
  case file; runs recorded via `chough cases run --environment local`.
- Repo checks: `swift test` green (no regressions), `tools/lint_limits.py` clean.

## Run log (real commands, real exit codes) — REQ-core-board-1/2/3

Verification at `17a2a17e94a34f78d14ec0c8aee3adc0923724d5` (branch
`q18-board-renderer`, clean tree). Every row names the command, its raw
summary line and its exit code.

- `swift test` (full, unfiltered) — **788 tests, 1 skipped, 0 failures in
  139.018 s**, exit **0**. This is the suite-level line; no filtered run
  stands in for it.
- `fledge run test` (the repository's own lane, `cmd = "swift test"`) —
  **788 tests, 1 skipped, 0 failures in 136.709 s**, `✅ test (138.3s)`,
  exit **0**.
- `fledge run lint` → `python3 tools/lint_limits.py` — **"lint: clean — every
  file under 800 lines, every function at complexity 15 or under"**, exit
  **0**. New file `Sources/TobKit/BoardRenderer.swift` is 101 lines;
  `Sources/tob/Commands/Quest.swift` is 434 of the 800 ceiling.
- `swift test --filter BoardRendererTests` — **9 tests, 0 failures**, exit
  **0** (supporting observation only, not the suite-level line): glyph per
  status, `├──`/`└──`/`│   ` tree shape, zero ANSI bytes with `color: false`,
  escapes only with `color: true`, and two renders byte-identical.
- `swift test --filter TobCommandTests` — **46 tests, 0 failures**, exit
  **0** (supporting observation): the real `QuestList` command, driven through
  `QuestList.parseAsRoot([]).run()` against a temp `TOB_QUESTS` root, prints
  the glyphs and the tree and no escape bytes when stdout is a pipe; and
  `QuestList.boardColor(isTerminal:noColor:)` is pinned at function level for
  the color decision (no terminal involved).
- The real binary, not only the helpers: `.build/debug/tob quest list` with a
  temp `TOB_QUESTS` root holding two quests, two subquests (one done) and a
  blocked quest — exit **0**, zero `\033` bytes in the piped output:

  ```
  ⬜ q-1  quest  Fix the login bug
  ├── ⬜ q-1-1  worker: qwen4  Verify the fix
  └── ✅ q-1-2  worker: none  Write the report
  ⛔ q-2  quest  Ship the release
      blocked: Waiting on Flint
  ```

  and a blocked **subquest** keeps its reason beneath its own row:

  ```
  ⬜ q-1  quest  Root goal
  ├── ⛔ q-1-1  worker: qwen4  Sub one
      blocked: Waiting on Flint
  └── ⬜ q-1-2  worker: bonsai  Sub two
  ```

  The empty-root path still prints `no quests yet. Start one with: tob quest
  new "<goal>"`, exit 0.

## One fix the build review found

The color decision read `NO_COLOR` as "present **and empty**" (`env["NO_COLOR"].map {
$0.isEmpty } == true`), which inverted the intent: a real terminal with `NO_COLOR`
unset got **no** color, and only an empty `NO_COLOR` enabled it. It is now the pure
`QuestList.boardColor(isTerminal:noColor:)` — color needs a terminal, and `NO_COLOR`
present and non-empty turns it off (no-color.org) — with a function-level pin in
`TobCommandTests.testQuestListColorDecisionNeedsATerminalAndHonorsNOColor`. The old
expression, evaluated on its own: unset → false, empty → true, `"1"` → false.
No live-pty experiment was used to decide this; the renderer's `color:` flag and the
decision's pure half carry the pins.

## Run log, round 2 — the review BLOCK's findings, at `11c20269`

Review came back BLOCK. Fixed on `q18-board-renderer`; every row below names the
command, its raw summary line and its exit code, at `11c20269` with a clean tree.

- `swift test` (full, unfiltered) — **789 tests, 1 skipped, 0 failures in
  147.595 s**, exit **0**. The suite-level line for this round (789, one more
  than round 1: the new color-wiring pin).
- `fledge run lint` → `python3 tools/lint_limits.py` — **"lint: clean — every
  file under 800 lines, every function at complexity 15 or under"**, exit
  **0**.
- `swift test --filter BoardRendererTests` — **9 tests, 0 failures**, exit 0
  (supporting observation).
- `swift test --filter TobCommandTests` — the quest pins plus the two color
  pins, exit 0 (supporting observation).
- The real binary again, `.build/debug/tob quest list`, exit **0**, zero `\033`
  bytes piped, and the status word back in both row shapes:

  ```
  ⬜ q-1  quest  waiting  Fix the login bug
  ├── ⬜ q-1-1  open  worker: qwen4  Verify the fix
  └── ✅ q-1-2  done  worker: none  Write the report
  ⛔ q-2  quest  blocked  Ship the release
      blocked: Waiting on Flint
  ```

### What each finding became

1. **HIGH — the status word is back.** A quest row is `id  kind  STATUS  goal`,
   a subquest row is `id  STATUS  worker: X  goal` (`Quest.swift`). The glyph
   decorates the status, it does not replace it, so REQ-core-board-1's "meaning
   never depends on color" holds for a terminal without the emoji and for a grep
   on `blocked`/`open`/`done`. The command pins now read the new labels
   (`⬜ q-1  quest  waiting  Fix the login bug`,
   `├── ⬜ q-1-1  open  worker: qwen4  Verify the fix`, …).
2. **Docs artifacts.** `changelog.d/2026-12-12-quest-list-renders-as-a-board.md`
   and the README's `tob quest <…>` row now describe the board, the status word
   and the `NO_COLOR` rule. (`docs/QUEST.md` prints no `quest list` sample, so
   nothing there went stale.)
3. **Color wiring pinned.** `QuestList.colorDecision(isTerminal:environment:)`
   holds the whole decision minus the terminal probe and the environment read,
   and its result *is* the `color:` argument `BoardRenderer.render` takes.
   `testQuestListColorDecisionNeedsATerminalAndHonorsNOColor` pins it at
   function level — terminal + no `NO_COLOR` → true, `NO_COLOR` present and
   non-empty → false, a pipe → false either way, and an unrelated
   environment key changes nothing. `testQuestListColorWiringFeedsTheRenderer-
   ColorFlag` feeds that decision to the renderer and asserts escapes appear on
   the terminal side and never on the pipe side, with the glyph and the status
   word in both. No terminal is opened in any of it.
4. **The tautology is gone.** `testColorFlagAddsStatusColorsToLabels` no longer
   counts resets against the codes it just counted; it compares one color render
   to a byte-exact golden (`expectedColor`, written as explicit escapes) as both
   a `String` and a `[UInt8]`. The pin bites: flipping one escape byte in the
   golden (`31` → `33`) fails it with two XCTAssertEqual failures, verified and
   then reverted.
5. **The comment matched the code.** The note line sits four spaces past the
   row's own tree prefix — under a child row's label, two columns right of a
   top-level row's. The comment says that now; the behavior did not change.
6. **Spec mapping and the change id were not touched.**

### A note on the round-2 test run

The first full `swift test` of this round hit the 700 s wall inside
`ComfyUITests.testHistoryExecutionErrorReportsTheFailure`, a pure JSON-parsing
test with no I/O. The box was the cause: load average 9.5 with ten stale
`xctest` processes from other checkouts, two of them orphans of this checkout's
own earlier runs. After killing this checkout's two orphans the same suite ran
to green in 147.6 s, exit 0. No test was skipped, retried or filtered to get
that line.

## Not done here (out of this dispatch's scope)

- `tob agent status` and `tob agents view` still render their own way (q-18-3).
- The docs artifacts in this change's `docs.md` — the `changelog.d` fragment and
  the README row for `tob quest list` — are untouched.
- No `chough cases` file was bound and no Chough session was opened or advanced:
  `chough next` reports no open session in this checkout, and starting a lifecycle
  is not this worker's call.

(Orchestrator follow-up, same day: the cases file WAS bound afterwards —
`.chough/cases/core.board-renderer.cases.toml`, both cases run passed at local —
and the docs artifacts WERE added in round 2. See the Requirement evidence table
below.)

## Requirement evidence

| REQ | Evidence |
|---|---|
| REQ-core-board-1 | BoardRendererTests 9 pins green + TobCommandTests quest-board pins green (swift test 789 tests / 1 skipped / 0 failures, exit 0 at 11c20269 clean tree, 2026-12-12; re-run green in the orchestrator checkout after merge); real `tob quest list` exit 0 with tree characters ├──/└──/│ and glyph beside each label, status word present in every row. Case TC-core-board-renderer-pins run passed (observation 2026-12-12-tc-core-board-renderer-pins) |
| REQ-core-board-2 | no-color render has zero ANSI escapes; color render differs only by escapes — byte-exact golden, mutation-checked (31→33 fails it, reverted); QuestList.colorDecision(isTerminal:environment:) pinned (terminal+no NO_COLOR true, NO_COLOR non-empty false, pipe false) and its result feeds BoardRenderer.render. Case TC-core-board-quest-list-command run passed |
| REQ-core-board-3 | two renders byte-identical (determinism pin); BoardRenderer.swift performs no file/env/terminal I/O (pure — second-family review pass, /tmp/q181-rescue/REVIEW-glm53.md) |

## Where these lessons go

- `specs/core/context.md`
