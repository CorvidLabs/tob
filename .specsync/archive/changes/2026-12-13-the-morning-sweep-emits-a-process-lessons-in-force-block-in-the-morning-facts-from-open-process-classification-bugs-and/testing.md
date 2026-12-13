---
change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
artifact: testing
---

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
