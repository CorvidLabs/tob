# Testing

Note: rows below record the suite size AT THE TIME of each round (253 → 256
after the ProjectScan tests → 257 after the depth-cap chain test). Later
numbers supersede earlier ones; earlier rows are kept as history.

- bash -n scripts/install.sh (parses; mktemp + trap verified by reading).
- swift build + swift test on the branch (253/0 baseline to hold).
- Doctor tests all pass explicit -r, so the default change is covered by a
  no-args run in a scratch directory (manual check, recorded below).
- YAML parse of ci.yml after the header rewrite.

## Evidence

- swift build: complete, no warnings. swift test: Executed 253 tests, with 0
  failures (2026-11-27, this branch).
- bash -n scripts/install.sh: parses.
- python3 yaml.safe_load on ci.yml: OK after the header rewrite.
- Doctor tests (missing root, unavailable binaries, success) all pass —
  each passes explicit -r, so the default change does not affect them.
- specsync check: core + ci materialized; full --strict still carries the
  68 pre-existing draft-scaffold warnings (unchanged, out of scope).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-5 | Doctor tests pass explicit -r (grep-verified); no-args default resolution read in Sources/tob/Tob.swift (cwd fallback); swift test 253/0 on this branch. |
| REQ-core-10 | status scan now uses the ONE shared implementation Sources/TobKit/ProjectScan.swift (maxDepth=4/maxEntries=2000, stderr truncation line), unit-tested by ProjectScanTests; swift test 253/0 at the time, 257/0 final. |

## Follow-up evidence (r-56 round 2)

- No-args doctor live run: in /tmp/tob-doctor-scratch, `tob doctor` printed
  "═══ Tob doctor — tob-doctor-scratch ═══", so the default root is the
  current directory; children were unavailable-annotated, so it exited 1
  with ✗ lines and no "doctor complete" (as REQ-core-5 requires).
- fledge.toml added `tasks.test` (swift test) and `lanes.pre-push`
  (build, doctor, test, test-pi): SpecSync's `change pr` requires a
  `pre-push` lane; without it the push gate failed. Declared in scope.
- The bounded scan is now ONE implementation: TobKit/ProjectScan.swift,
  used by both `tob projects` and `tob status` (finding 3 fixed properly).
- swift test: 253/0 on this tree; TobCommand tests 28/0.

## Evidence (r-56b round 3)

- ProjectScanTests: Executed 3 tests, with 0 failures (depth cap both sides,
  entry-cap stderr truncation via temp-file capture, custom marker set).
- Full suite: Executed 257 tests, with 0 failures (2026-11-27, after the depth-cap chain test; 256 before it).
- chough cases check: exit 0. specsync check --strict: same 68 pre-existing
  draft warnings, 0 failed.
- Process lesson (recorded also in context): stderr capture via a pipe in an
  XCTest deadlocks (the dup2'd fd is held by the test process itself, so EOF
  never arrives); capture to a temp file instead. The hang left zombie
  xctest processes that blocked later runs until killed.
