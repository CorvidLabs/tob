# Plan

## Approach
Small, independent edits per leftover: doctor's default root becomes the
current directory; `tob status` adopts the same bounded scan as `tob
projects` (depth 4, 2000 entries, stderr truncation); install.sh moves to
mktemp -d with a trap; hygiene edits (Hc.swift comment, DEVELOPERS.md HTTPS,
Package.swift header, README Herdr row, ci.yml two-phase header) are made by
hand. Canonical specs are materialized from the deltas in this change.

## Out of scope
The hosted-runner flip (tob#52), visibility steps, records/spec-line `/Users/tob`
cleanup (Leif's call), CONTRIBUTING/SECURITY (separate Track A items).

## Steps
1. Doctor default → cwd in Sources/tob/Tob.swift + help text.
2. Status bounded scan in Sources/tob/Tob.swift.
3. install.sh mktemp + trap; bash -n.
4. Hygiene edits: Hc.swift, DEVELOPERS.md, Package.swift, README.md, ci.yml (+ YAML parse).
5. Materialize deltas: specs/core/requirements.md (REQ-core-5, REQ-core-10), specs/ci/ci.spec.md (Purpose).
6. swift build + swift test (hold the 253/0 baseline).

## Risks
- The doctor default change could break a test that relies on the old
  default — all existing doctor tests pass explicit `-r`, verified by grep.
- REQ-core-10 canonical text grows; the delta keeps the exact existing text
  plus the added shared-scan sentences to avoid paraphrase drift.

## Constraints consulted
- Leif's work plan (pi chat t14z, 2026-11-27), Track A items 3 and 5.
- REQ-core-10's existing bounded-scan acceptance criteria (numbers fixed).
- Leif's 2026-11-27 HTTPS decision for tob dependencies (docs consistency).
