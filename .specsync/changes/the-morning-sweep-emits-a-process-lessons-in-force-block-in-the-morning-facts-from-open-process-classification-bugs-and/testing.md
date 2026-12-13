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
