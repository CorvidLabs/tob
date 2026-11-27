# Lesson bundle: tracka-leftovers-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: TrackA-leftovers-1
- **Kind**: Feature
- **Specs**: core, ci
- **Paths**: Sources/tob/Tob.swift, Sources/TobKit/Hc.swift, Sources/TobKit/ProjectScan.swift, Tests/TobKitTests/ProjectScanTests.swift, scripts/install.sh, docs/DEVELOPERS.md, README.md, Package.swift, .github/workflows/ci.yml, fledge.toml, specs/core/requirements.md, specs/ci/ci.spec.md, specs/core/core.spec.md, specs/core/history/tracka-leftovers-1.md, specs/ci/history/tracka-leftovers-1.md
- **Acceptance**: tob doctor with no -r targets the current directory; tob status shares the bounded scan contract via one TobKit implementation (Sources/TobKit/ProjectScan.swift: depth 4, 2000 entries, stderr truncation line, unit-tested); install.sh uses mktemp -d with a trap and never a fixed /tmp path; no /Users/tob literal remains in Sources/ comments; DEVELOPERS.md is HTTPS-only; Package.swift + README are machine-neutral; ci.yml header states both REQ-ci-1 phases; fledge.toml provides the pre-push lane SpecSync's push gate requires; swift test passes (256/0).

## Evidence

- Verification commit: `84ad8e96fdede4c4fe3e29abc1ab8191539ca0a5`
- Base commit: `269f32a4242bbe25c4a67de83e465ac2fd0f8bdf`
- Verified by: `specsync check --spec ci --spec core --spec package`

## From the change's context.md

# Context — tracka-leftovers-1

## Why

Leif's work plan (pi chat t14z, 2026-11-27) Track A item 5 names the
leftovers from the external review of main @ 919bea5: doctor's default root,
status's missing scan caps, install.sh's fixed /tmp path, stale Package.swift
and ci.yml comments. The PII sweep (Track A item 3) added the Hc.swift
comment path and the SSH URLs in DEVELOPERS.md.

## Decisions

- Doctor's default becomes the current directory (reviewer's suggestion;
  the hardcoded `~/Development/CorvidLabs/chough` default is Leif-machine
  knowledge a stranger's binary shouldn't carry).
- The scan contract (depth 4, 2000 entries, stderr truncation) becomes one
  shared rule stated once in REQ-core-10; status now uses the same numbers.
- Fixtures and the canonical spec example line `/Users/tob/.local/bin/hc`
  (REQ-core-11) stay: fixtures are test data; the spec line is a record and
  changing records needs Leif (listed in the report).

## Dead ends

- The interview requires affected_specs and affected_paths before approval;
  answering acceptance_criteria alone is not enough. Order: acceptance_
  criteria → affected_specs → affected_paths → public_contract →
  architecture_risk.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
- `specs/ci/context.md`
