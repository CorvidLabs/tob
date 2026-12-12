---
change: the-board-renderer-renders-tob-s-own-command-output-as-a-quest-board-tree-characters-status-glyphs-glanceable
artifact: testing
---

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

## Not done here (out of this dispatch's scope)

- `tob agent status` and `tob agents view` still render their own way (q-18-3).
- The docs artifacts in this change's `docs.md` — the `changelog.d` fragment and
  the README row for `tob quest list` — are untouched.
- No `chough cases` file was bound and no Chough session was opened or advanced:
  `chough next` reports no open session in this checkout, and starting a lifecycle
  is not this worker's call.
