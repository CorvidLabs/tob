# Lesson bundle: fix-ci-req-canonical-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Fix-ci-req-canonical-1
- **Kind**: Feature
- **Specs**: ci
- **Paths**: specs/ci/requirements.md, .github/workflows/release.yml, .github/workflows/chough-labels.yml
- **Acceptance**: specs/ci/requirements.md contains exactly ONE REQ-ci-1 definition — the two-phase contract materialized verbatim from the approved ci-two-phase-1 delta (Astra r8 F0: the unapproved paraphrase with a dropped checksum clause is removed). release.yml + chough-labels.yml header comments state the PRE-switch reality honestly and name the post-switch flip (Astra r8 F1: no more present-tense assertions above pre-switch code). YAML parses.

## Evidence

- Verification commit: `1d0cfc52f77a9bf19341e58fcb862941b23cafd4`
- Base commit: `bd18eb57a27db4050319d161e644dd4b0cecd815`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

Astra r8 (/tmp/reviews/astra-round8.md) blocked the visibility-switch pre-flight
on three findings: F0 — specs/ci/requirements.md held TWO REQ-ci-1 definitions,
the approved two-phase text (materialized verbatim from ci-two-phase-1) plus an
unapproved hand-written paraphrase whose checksum clause was dropped; the
materialization of the later Modified delta APPENDED instead of replacing, and
the earlier Added delta never materialized as approved. F1 — release.yml and
chough-labels.yml header comments assert the post-switch hosted state in
present tense above pre-switch self-hosted runs-on lines. F2 — the
canonical-loss check is a no-op in work clones (no usable default branch);
upstream chough/specsync issue candidate, not fixable here.

This change fixes F0 (one definition: the approved two-phase text) and F1
(honest PRE-SWITCH comments naming the flip and tob#52).

## From the change's design.md

# Design
No design change — canonical-file repair to match the approved contract.

## From the change's testing.md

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

## Where these lessons go

- `specs/ci/context.md`
