---
kind: session
id: 2026-12-08-2026-12-08-fix-guide-models-flint-to-ternary
aliases: [2026-12-08-fix-guide-models-flint-to-ternary]
objective: "Update tob's model guide to the current team: orchestraSummary in Sources/TobKit/TobKit.swift and docs/MODELS.md still seat Flint (omlx/flint-oQ4e, flint-worker/flint-reviewer), which the server no longer serves; the third seated model is Ternary-Bonsai-2.5-27B-mlx-2bit (short name 404s). Correct context-window wording (guide says 256K for all; server reports GLM/Qwen 1048576, Ternary 262144). Wording-drift test must lock the new seats. Found by Grok's 2026-12-08 test (MAJOR-2)."
stage: done
stage_status: archived
iteration: 1
native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
observations: [2026-12-08-guide-models-current-team-tests]
closed: 2026-12-08
outcome: done
---
# Update tob's model guide to the current team: orchestraSummary in Sources/TobKit/TobKit.swift and docs/MODELS.md still seat Flint (omlx/flint-oQ4e, flint-worker/flint-reviewer), which the server no longer serves; the third seated model is Ternary-Bonsai-2.5-27B-mlx-2bit (short name 404s). Correct context-window wording (guide says 256K for all; server reports GLM/Qwen 1048576, Ternary 262144). Wording-drift test must lock the new seats. Found by Grok's 2026-12-08 test (MAJOR-2).

## Goal

Update tob's model guide to the current team: orchestraSummary in Sources/TobKit/TobKit.swift and docs/MODELS.md still seat Flint (omlx/flint-oQ4e, flint-worker/flint-reviewer), which the server no longer serves; the third seated model is Ternary-Bonsai-2.5-27B-mlx-2bit (short name 404s). Correct context-window wording (guide says 256K for all; server reports GLM/Qwen 1048576, Ternary 262144). Wording-drift test must lock the new seats. Found by Grok's 2026-12-08 test (MAJOR-2).

## Where it stands

## Decisions and why

## What was verified

- swift test at df5abb5: 589 tests, 1 skipped, 0 failures (full suite; WordingDriftTests 3/3 green); tob guide models names exactly the served team (GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit) with zero flint seats. ^2026-12-08-guide-models-current-team-tests

## Bugs

None.

## Open threads

## Timeline

- 2026-12-08T21:24:25Z · start · intent → intent · 2026-12-08-fix-guide-models-flint-to-ternary ^t-1cdf8b
  - revision: a8c86226f7602f4ee6e8c392a98b390af672df4d
  - by: unknown agent (hc t14z)
- 2026-12-08T21:26:52Z · direct-native-write · intent → intent · update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat's lifecycle records changed outside Chough: state.json changed; state stays draft ^t-2da980
  - native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
  - revision: 7bd5dd7d4ed68026295e8154ef2fda24308193c4
  - direct_write:
    - change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
    - files:
      - state.json: changed
    - before_state: draft
    - after_state: draft
  - by: unknown agent (hc t14z)
- 2026-12-08T21:26:52Z · advance · intent → design · Definition approved by Leif ('Yes, approve'); implementation starts ^t-01dbf9
  - native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
  - revision: 7bd5dd7d4ed68026295e8154ef2fda24308193c4
  - by: unknown agent (hc t14z)
- 2026-12-08T21:26:52Z · advance · design → plan · Definition approved by Leif ('Yes, approve'); implementation starts ^t-45021d
  - native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
  - revision: 7bd5dd7d4ed68026295e8154ef2fda24308193c4
  - by: unknown agent (hc t14z)
- 2026-12-08T21:26:52Z · advance · plan → build · Definition approved by Leif ('Yes, approve'); implementation starts ^t-2ef235
  - native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
  - gate: native:approved
  - revision: 7bd5dd7d4ed68026295e8154ef2fda24308193c4
  - by: unknown agent (hc t14z)
- 2026-12-08T22:25:56Z · direct-native-write · build → build · update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification.json added, verification-attempts.json added; state approved → draft ^t-21519f
  - native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
  - revision: 6281721b93ce668bb0f7a2eee5983ff5167e09c0
  - direct_write:
    - change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: draft
  - by: unknown agent (hc t14z)
- 2026-12-08T22:25:56Z · direct-native-write · build → build · update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat's lifecycle records changed outside Chough: state.json removed, approvals.json removed, verification.json removed, verification-attempts.json removed; state approved → none ^t-0f25c1
  - native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
  - revision: 6281721b93ce668bb0f7a2eee5983ff5167e09c0
  - direct_write:
    - change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
    - files:
      - state.json: removed
      - approvals.json: removed
      - verification.json: removed
      - verification-attempts.json: removed
    - before_state: approved
    - after_state: none
  - by: unknown agent (hc t14z)
- 2026-12-08T22:25:56Z · advance · build → test · Review round 1 (qwen4-reviewer): product content confirmed correct; MAJOR record gap fixed with real test evidence; MINORs fixed at d09f27f ^t-1382c2
  - native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
  - gate: native:archived
  - revision: 6281721b93ce668bb0f7a2eee5983ff5167e09c0
  - by: unknown agent (hc t14z)
- 2026-12-08T22:25:57Z · advance · test → accept · Leif's scoped review recorded as pass ('Approve + ship', structured interview 2026-12-08) ^t-f5f1ec
  - native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
  - gate: native:archived
  - revision: 6281721b93ce668bb0f7a2eee5983ff5167e09c0
  - by: unknown agent (hc t14z)
- 2026-12-08T22:25:58Z · advance · accept → done · Change shipped and archived ^t-7aaef9
  - native_change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
  - gate: native:archived
  - revision: 6281721b93ce668bb0f7a2eee5983ff5167e09c0
  - by: unknown agent (hc t14z)

Closed 2026-12-08: done.

## Receipts

```yaml
receipts:
  - id: 2026-12-08-guide-models-current-team-tests
    claim: "swift test at df5abb5: 589 tests, 1 skipped, 0 failures (full suite; WordingDriftTests 3/3 green); tob guide models names exactly the served team (GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit) with zero flint seats."
    result: passed
    revision: df5abb5a0afaf7547ebeaae2dc56d73619c5fb69
    environment: local
    content: 8bb71e2a9f59787d590633263941b8151d1f891801cd589ab2d1ea4b2b8fb84b
    criteria: TOB-2
    requirements: REQ-core-52
    observed: 2026-12-08T21:57:43Z
    actor: unknown agent (hc t14z)
```
