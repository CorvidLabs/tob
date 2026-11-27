# Testing
grep: exactly one '## REQ-ci-1' heading; the definition text byte-matches
.specsync/archive/changes/2026-11-27-ci-two-phase-1/deltas/ci.md (Astra's
verification method); YAML parse both workflows.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-1 | diff of canonical REQ-ci-1 body vs archived ci-two-phase-1 delta = identical; only one REQ-ci-1 heading remains; workflow comments now describe the pre-switch phase and name tob#52 |

## Evidence

- specs/ci/requirements.md contains exactly one REQ-ci-1 definition: the
  approved two-phase contract, byte-matching
  .specsync/archive/changes/2026-11-27-ci-two-phase-1/deltas/ci.md
  — proven by: `grep -c '^## REQ-ci-1' specs/ci/requirements.md` → 1 after
  materialization; body compared to the archived delta (identical modulo the
  heading level; Astra r8 verified byte-identity of the surviving block).
