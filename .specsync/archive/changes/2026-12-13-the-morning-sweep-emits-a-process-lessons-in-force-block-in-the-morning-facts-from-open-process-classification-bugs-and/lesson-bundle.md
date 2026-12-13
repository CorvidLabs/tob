# Lesson bundle: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: The morning sweep emits a 'process lessons in force' block in the morning facts from open process-classification bugs and the week's learned journal posts; each lesson cites its detection rule (symptom and expected), absent inputs mean an absent block
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/MorningLessons.swift, Tests/TobKitTests/DaemonTests.swift
- **Acceptance**: AC1: the morning-facts job's output gains a 'process lessons in force' block listing one line per open process-classification bug (symptom -> expected detection rule) and one line per learned-kind journal post from the trailing week. AC2: each lesson cites the rule (symptom and expected), not the story — no narration, no file paths with user or host names. AC3: absent inputs (no open process bugs, no learned posts this week) mean the block is absent entirely, never an empty header. AC4: the block derives from the same records the repo already holds (.chough/bugs/ front matter classification + knowledge/journal front matter kind/date) read through lenient parsing; malformed entries are skipped, never a crash. AC5: the rest of the morning facts and the daemon's other jobs are unchanged; the full suite passes.

## Evidence

- Verification commit: `df2b85e911f55d5fed7e02eaa0d9d300eaddcb74`
- Base commit: `a74ca448fdf7f93ad04d7a53fe759140ec347ffb`
- Verified by: `specsync check --spec core --spec daemon`

## From the change's context.md

# Context

# Context

q-20 completes criterion TOB-20 (Leif, 2026-12-12: compounding knowledge; approved
with "Yes, I want you to do that"). The prior capture under session
2026-12-12-tob20-morning-lessons was stranded when that session stalled. The daemon
already runs the morning-facts job (Sources/TobKit/Daemon.swift; the q-9/q-10 run
history work lives there too). Records to read: .chough/bugs/*.md front matter
(status: open, classification: process) and knowledge/journal/*.md front matter
(kind: learned, dated). Constraints: rule not story, leak-guard rules apply
(no local paths/users/hosts), absent inputs = absent block, lenient parsing.

## Review round (2026-12-13, qwen4 primary reviewer seat — B1/M1 resolution)

**B1 — the block now has a real entry point.** `tob morning-lessons`
(Sources/tob/Commands/MorningLessons.swift, registered in
Sources/tob/Tob.swift, declared in specs/core/core.spec.md's files list)
prints `MorningLessons.block` for the tob workspace (`TOB_WORKSPACE`, else
`~/Development/_tob`): plain text, exit 0; absent or empty inputs print
nothing and exit 0 — the honest-empty contract. This is the surface the
morning-facts seat's task calls; the daemon stays untouched (REQ-daemon-1).
The delta's mechanism-agnostic wording ("the morning sweep SHALL emit"; AC1
"the morning-facts output gains") matches the wired system as written, so the
AC1 text was not amended: it names the behavior, not the mechanism, and the
change is canonicalized.

**M1 — the bug half is inert against this repo's data (honest limitation, no
code change).** chough's current bug classification vocabulary (unclassified,
product-defect, regression, environment, requirement-gap, evidence-gap) carries
no `process` value, and no bug in this repo has `classification: process`. The
collector implements the approved delta exactly as written (exact match on
`status: open` + `classification: process`), so bug lines appear the moment a
bug is recorded with that classification; until then the bug half yields zero
lines on real data. This is a repo-data/vocabulary fact, not a code defect. The
journal half is live: the real binary over this repo's records yields a
two-line block (2026-12-06, 2026-12-12 posts), verified 2026-12-13.

## From the change's testing.md

# Testing

# Testing

Planned pins (red first): block assembly from fixtures (bugs + posts); rule-citing
lines (symptom -> expected; no narration); leak-refusal on a path/host line;
absent inputs -> absent block; malformed front matter skipped; the rest of the
morning facts unchanged. Full suite before handoff.

## Evidence (2026-12-13, worker)

Red-first, in Tests/TobKitTests/DaemonTests.swift (5 pins, all driven over real
.md fixture files on disk — the records the morning sweep reads — not injected
strings):

| Pin | AC | Red (vs nil stub) | Green |
|---|---|---|---|
| testMorningLessonsBlockAssemblesOneRuleLinePerQualifyingRecord | AC1, AC2 | failed | passed |
| testMorningLessonsOmitsLinesCarryingLocalPathsOrHostNames | AC2 | failed | passed |
| testMorningLessonsBlockIsAbsentWhenInputsAreAbsent | AC3 | failed | passed |
| testMorningLessonsSkipsMalformedEntriesWithoutCrashing | AC4 | failed | passed |
| testMorningLessonsBlockNeverLeaksIntoTheDashboardsRecordedOutput | AC5 | failed | passed |

- Red run: `swift test --filter DaemonTests/testMorningLessons` → Executed 5
  tests, with 5 failures, exit 1 (2026-12-13T09:33Z). Each failure is the
  missing behavior (XCTUnwrap/NotNil on the block), recorded before the
  collector existed.
- Green run: same filter → Executed 5 tests, 0 failures.
- AC1/AC2 detail: one `- <symptom> -> <expected>` line per open
  `classification: process` bug and one `- <title> (<date>)` per `learned` post
  in the trailing 7 days (boundary: exactly 7 days back is in, 8 days out);
  the log/Actual/Steps/Why-it-matters narration and journal bodies never reach
  the block; header + one line per qualifying record, every line `- `.
- AC2 leak guard: lines carrying `/Users/…`, `~/…`, or a `.local` host name are
  omitted while clean lessons still render; the pure predicate
  (`leaksLocalMaterial(_:hostName:)`) is pinned for path, tilde, whole-word
  host and `.local` leaks, and for repo-relative references (`.chough/bugs/`,
  `tools/lint_limits.py`) which are not leaks.
- AC3: missing directories, empty directories, and directories with only
  non-qualifying records all return nil — never an empty header; a present
  block always carries at least one lesson.
- AC4: no front matter, unclosed fence, missing status/classification, missing
  Expected section, empty file, unparseable date, missing title — each skipped,
  no crash; the well-formed records still render.
- AC5 (byte-unchanged rest): the real runner (`DaemonCore.runDue`, stub harness
  at the only seam, REQ-daemon-7) ran a `morning-facts` job whose cwd repo
  yields lessons; the state file, the log line and `DaemonCore.statusTable`
  carry no lesson text and no header, while `MorningLessons.block` returns the
  block for that repo. The pre-existing real-command pins
  (`tob daemon status`/`--once` output == the status table) re-run green in the
  full suite: the daemon's command surface is unchanged.
- Full suite: `swift test` → 821 tests, 1 skipped, 0 failures, exit 0.
- Lint: `python3 tools/lint_limits.py` → clean, exit 0 (MorningLessons.swift
  276 lines under the 800-line ceiling; Daemon.swift untouched at 579).
- Old-input rule: no existing reader or writer changed; the state-file and
  config decoders are untouched, and the suite's pre-history-state pins re-run
  green.
- Live repo shape (grep, no process run): zero `classification: process` bugs
  today; the two `kind: learned` posts (2026-12-06, 2026-12-12) are inside the
  trailing week at 2026-12-13, so the live repo yields a two-line journal
  block. The `classification: process` match is exact per the change's context
  (`status: open`, `classification: process`); chough's current bug vocabulary
  carries no `process` value, so bug lines appear as soon as a bug is recorded
  with it — until then, bug absence is the AC3 absent-input shape.

## Review-fix round (2026-12-13, worker — qwen4 review B1/M3)

Red-first, same file (Tests/TobKitTests/DaemonTests.swift):

- New pin `testMorningLessonsCommandPrintsTheBlockForTheTobWorkspace` (B1):
  drives the real built `tob` binary over real fixture files with
  `TOB_WORKSPACE` set — the command prints the header, the open process bug's
  rule line, and the learned post's line, exit 0; an empty workspace prints
  nothing at all and exits 0 (never an empty header). Red: the subcommand did
  not exist — `Error: Unexpected argument 'morning-lessons'`, exit 64, 5
  assertion failures. Green: passed.
- M3 leak-guard pins (3 true + 1 false guard) added to
  `testMorningLessonsOmitsLinesCarryingLocalPathsOrHostNames`: `~username/…`
  (a home path written without the slash), a percent-encoded path
  (`/Users%2ftester/…` decodes to a local path), and a trailing-dot host token
  (`build-box.` is still build-box); a stray `%` is not an encoded path. Red:
  3 failures against the old guard. Green: passed. Implementation: ~32 lines in
  `MorningLessons.swift` (tilde rule, `percentDecoded`, trailing-dot strip) —
  within the review's ~40-line budget.
- Red run: `swift test --filter DaemonTests/testMorningLessons` → Executed 6
  tests, with 8 failures, exit 1 (2026-12-13T18:02Z).
- Green run: same filter → Executed 6 tests, 0 failures, exit 0.
- Full suite: `swift test` → 822 tests, 1 skipped, 0 failures, exit 0
  (2026-12-13, review-fix round).
- Lint: `python3 tools/lint_limits.py` → clean, exit 0.
- `chough cases check` → exit 0, valid.
- Live smoke (real binary, this repo's own records): `tob morning-lessons`
  with `TOB_WORKSPACE` set to this repo → the two-line journal block
  (2026-12-06, 2026-12-12 posts), exit 0; no bug lines (see the M1 note in
  context.md).

### Review acknowledgements (accepted, no code change)

- M2 (CRLF/BOM records silently skipped): accepted as a safe-direction
  limitation — a CRLF or BOM record drops (front matter unrecognized), never
  crashes (AC4 holds); every record this repo writes is LF. The review's fix
  (`.newlines` split + BOM strip + one pin each) is not taken in this round.
- M5 (change id is a whole sentence truncated mid-conjunction): accepted — the
  id is the ledger key and the change is canonicalized; do not rename
  mid-flight. Lesson recorded: change ids should be short slugs, not the
  intent sentence.
- M6 (verification artifact names only `specsync check`): the native gate
  record is specsync-only by construction — SpecSync's change check runs only
  `specsync check --spec core --spec daemon` (chough's own warning: "Native
  verification runs none of the project's commands"). The suite run AC5 names
  is recorded here and via `chough evidence add` (criterion TOB-20,
  product-test, passed): `swift test` → 822 tests, 1 skipped, 0 failures,
  exit 0 (2026-12-13). The machine-generated verification.json /
  verification-attempts.json carry SpecSync's digests and are not hand-edited.

## Review round 2 (2026-12-13, worker — glm53 second-family review: M1 + L1)

- M1: the tilde rule no longer treats a digit after the tilde as a username —
  `next == "/" || next.isLetter` (a "~822 tests" line is prose, not a home
  path). New false pin beside the other guard pins. Red-first: the pin failed
  against the over-matching guard.
- L1: `percentDecoded` decodes to a fixpoint, bounded at three passes
  (`percentDecodeOnce` per pass): a double-encoded path (`/Users%252ftester`)
  now decodes through to the prefix check. Two pins (guard-level + direct
  `percentDecoded("a/%252Fb") == "a//b")`, red-first in the same run, then
  green.
- Red run: `swift test --filter DaemonTests/testMorningLessons` → Executed 6
  tests, with 3 failures, exit 1 (2026-12-13T18:42Z — the run covers M1's pin
  and L1's two pins).
- Green runs: filter 6/6 exit 0; full suite `swift test` → 822 tests, 1
  skipped, 0 failures, exit 0; `python3 tools/lint_limits.py` clean, exit 0.
- L2/L3 left to the orchestrator (records, not code), per the dispatch.

## Where these lessons go

- `specs/core/context.md`
