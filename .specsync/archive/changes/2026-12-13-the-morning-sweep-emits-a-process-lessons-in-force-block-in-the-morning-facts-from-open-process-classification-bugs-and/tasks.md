---
change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
artifact: tasks
---

# Tasks

# Tasks

- [x] Chough session 2026-12-13-tob20-morning-lessons-2 bound to TOB-20
- [x] SpecSync change created; interview answered; delta REQ-core-morning-lessons-1 drafted
- [x] Red-first pins (worker)
- [x] Implementation (worker)
- [x] Full suite + lint + evidence (worker)

## Evidence

- 2026-12-13 · red-first: 5 pins appended to Tests/TobKitTests/DaemonTests.swift
  (testMorningLessonsBlockAssemblesOneRuleLinePerQualifyingRecord,
  testMorningLessonsOmitsLinesCarryingLocalPathsOrHostNames,
  testMorningLessonsBlockIsAbsentWhenInputsAreAbsent,
  testMorningLessonsSkipsMalformedEntriesWithoutCrashing,
  testMorningLessonsBlockNeverLeaksIntoTheDashboardsRecordedOutput), run
  against a nil-returning stub: `swift test --filter DaemonTests/testMorningLessons`
  → 5 tests, 5 failures, exit 1 — each pin failing on the missing behavior, not
  a compile error.
- 2026-12-13 · implementation: Sources/TobKit/MorningLessons.swift (pure
  collector: lenient front matter, open `classification: process` bug →
  `- <symptom> -> <expected>` rule line, `learned` post in the trailing 7 days
  → `- <title> (<date>)`, leak guard on the assembled line, nil when inputs
  are absent); the public `MorningLessons.block(repoRoot:now:calendar:)` is the
  seam the morning-facts job's output path takes the block from — the daemon
  core itself is untouched (REQ-daemon-1: the daemon knows no domain), so the
  change stays core-scoped with the drafted REQ-core-morning-lessons-1 delta.
  Same filter → 5/5 passed.
- 2026-12-13 · full suite: `swift test` → 821 tests, 1 skipped, 0 failures,
  exit 0 (the pre-existing real-command pins for `tob daemon status`/`--once`
  re-run green: the daemon's command surface is unchanged).
- 2026-12-13 · lint: `python3 tools/lint_limits.py` → clean, exit 0.
- 2026-12-13 · real-data shape (grep of this repo's records, no process run):
  no `.chough/bugs/*.md` carries `classification: process` today, and the two
  `kind: learned` posts (2026-12-06, 2026-12-12) sit inside the trailing week
  at 2026-12-13 — so the live repo yields a two-line journal block and no bug
  lines; the collector reads real files in the pins.
- Open thread for the orchestrator: the morning-facts seat's task text lives in
  the user's tob.toml (outside this checkout); wiring the block into the note
  the seat writes is a config step, not a code step — the daemon is
  domain-agnostic (REQ-daemon-1) and the seam above is what the morning-facts
  output path takes the block from.
- 2026-12-13 · review-fix round (qwen4 review): B1 — added the
  `tob morning-lessons` command (Sources/tob/Commands/MorningLessons.swift,
  registered in Sources/tob/Tob.swift, declared in specs/core/core.spec.md's
  files list): prints `MorningLessons.block` for the tob workspace
  (TOB_WORKSPACE, else ~/Development/_tob), plain text, exit 0; absent or
  empty inputs print nothing, exit 0. New pin drives the real binary over real
  fixture files (red: unknown subcommand, exit 64; green: passed). The delta's
  mechanism-agnostic AC1 wording matches the wired system and was not amended.
- 2026-12-13 · review-fix round: M3 — the leak guard closes the three exotic
  gaps the review named (`~username` without the slash, percent-encoded paths,
  trailing-dot host tokens): 3 true pins + 1 false guard, red-first, ~32 lines
  of implementation. M1 — honest limitation noted in context.md (no bug carries
  `classification: process` in chough's current vocabulary; the bug half is
  inert on real data until one does; the journal half is live, verified with
  the real binary over this repo's records). M2/M5/M6 — accepted as noted in
  testing.md; the suite run is recorded via `chough evidence add` (TOB-20,
  product-test, passed).
- 2026-12-13 · review-fix round checks: filter 6/6 exit 0; full suite 822
  tests, 1 skipped, 0 failures, exit 0; lint clean; `chough cases check` exit
  0; live smoke over this repo's records → two-line journal block, exit 0.
- 2026-12-13 · correction to the open thread above (review B1): the wiring is
  no longer only a config step — the code surface now exists
  (`tob morning-lessons`). What remains for the orchestrator is the config
  step: the morning-facts seat's task text (the user's tob.toml, outside this
  checkout) should call `tob morning-lessons` when producing the morning
  facts.
