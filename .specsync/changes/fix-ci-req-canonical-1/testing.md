# Testing
grep: exactly one '## REQ-ci-1' heading; the definition text byte-matches
.specsync/archive/changes/2026-11-27-ci-two-phase-1/deltas/ci.md (Astra's
verification method); YAML parse both workflows.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-1 | diff of canonical REQ-ci-1 body vs archived ci-two-phase-1 delta = identical; only one REQ-ci-1 heading remains; workflow comments now describe the pre-switch phase and name tob#52 |

## Acceptance-criterion evidence

| AC | Proof |
|---|---|
| Exactly one REQ-ci-1, byte-matching the archived delta | `grep -c '^## REQ-ci-1\|^### REQ-ci-1' specs/ci/requirements.md` = 1 (after materialization); `diff <(sed -n '/^## REQ-ci-1/,$p' specs/ci/requirements.md) <(sed -n '/^### REQ-ci-1/,$p' .specsync/archive/changes/2026-11-27-ci-two-phase-1/deltas/ci.md)` modulo heading level — the body text is the archived contract verbatim (Astra verified byte-identity pre-change; this change only removes the paraphrase above it) |
