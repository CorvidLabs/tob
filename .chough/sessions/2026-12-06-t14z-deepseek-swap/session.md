---
kind: session
id: 2026-12-06-t14z-deepseek-swap
aliases: [t14z-deepseek-swap]
objective: "Swap the worker and deep-reviewer seats from Flint to DeepSeek V4.1 Flash Coder: update docs/OMLX.md, docs/ORCHESTRATION.md, docs/DESIGN-provider-layer.md, replace the flint templates in herdr-templates/ with the deepseek ones, and keep the team table honest. Covers TOB-5 (local-first seats)."
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
pr: ""
criteria: [TOB-5]
requirements: []
cases: []
design: []
files: []
observations:
  - 2026-12-06-worker-deep-reviewer-seats-swapped-from-flint-to-deepseek-v4-1
  - 2026-12-06-swift-test-552-executed-1-skipped-0-failures-daemontests-28
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
---
# Swap the worker and deep-reviewer seats from Flint to DeepSeek V4.1 Flash Coder: update docs/OMLX.md, docs/ORCHESTRATION.md, docs/DESIGN-provider-layer.md, replace the flint templates in herdr-templates/ with the deepseek ones, and keep the team table honest. Covers TOB-5 (local-first seats).

## Goal

Swap the worker and deep-reviewer seats from Flint to DeepSeek V4.1 Flash Coder: update docs/OMLX.md, docs/ORCHESTRATION.md, docs/DESIGN-provider-layer.md, replace the flint templates in herdr-templates/ with the deepseek ones, and keep the team table honest. Covers TOB-5 (local-first seats).

## Where it stands

## Decisions and why

- leif decided "Implementation review of swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder (PR #99)": "Yes" (pi chat (pi harness session t14z), 2026-12-06: Leif's reply 'Yes' confirming the accept decision for the DeepSeek seat swap (PR #99)); recorded by pi-t14z; a relayed claim, not authenticated; ran specsync change review swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder as 0xLeif with verdict pass

## What was verified

- [Worker + deep-reviewer seats swapped from Flint to DeepSeek V4.1 Flash Coder: two live worker tasks verified by diff and tests (ec4e0e8, c256948), cross-family review Verdict: pass (qwen38-reviewer), tob seat list resolves deepseek/deepseek-review, AGENTS.md and docs updated, flint templates retired from herdr-templates/](evidence/2026-12-06-worker-deep-reviewer-seats-swapped-from-flint-to-deepseek-v4-1.md)
- [swift test: 552 executed, 1 skipped, 0 failures (DaemonTests 28, DashboardTests 12 incl testModelKeyFromAgentName w-pi-tob→deepseek and testParseScorecardKeepsTeamModelsOnly DeepSeek row, OnboardTests 22 incl template-load + roster resolve); lint_limits clean; specsync check green](evidence/2026-12-06-swift-test-552-executed-1-skipped-0-failures-daemontests-28.md)

## Open threads

## Timeline

- 2026-12-06T14:25:32Z · start · intent → intent · t14z-deepseek-swap ^t-a32e30
  - revision: 4a67c8c90f0566c639a02eab0cbe05334c098d87
  - by: unknown agent (hc t14z)
- 2026-12-06T15:23:44Z · advance · intent → design ·  ^t-abda10
  - revision: a30afe35e9460a1a4066c732668f618183a53619
  - by: unknown agent (hc t14z)
- 2026-12-06T15:23:46Z · advance · design → plan ·  ^t-c4db0b
  - revision: a30afe35e9460a1a4066c732668f618183a53619
  - by: unknown agent (hc t14z)
- 2026-12-06T15:23:55Z · advance · plan → build · native:verifying ^t-8c2ef7
  - native_change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
  - gate: native:verifying
  - revision: a30afe35e9460a1a4066c732668f618183a53619
  - by: unknown agent (hc t14z)
- 2026-12-06T15:24:02Z · advance · build → test · native:verifying ^t-75f7f5
  - native_change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
  - gate: native:verifying
  - revision: a30afe35e9460a1a4066c732668f618183a53619
  - by: unknown agent (hc t14z)
- 2026-12-06T15:24:21Z · advance · test → accept · native:verifying ^t-811bbf
  - native_change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
  - gate: native:verifying
  - revision: a30afe35e9460a1a4066c732668f618183a53619
  - by: unknown agent (hc t14z)
- 2026-12-06T15:24:27Z · gate-opened · accept → accept · Implementation review of swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder (PR #99) ^t-59d081
  - native_change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
  - revision: a30afe35e9460a1a4066c732668f618183a53619
  - holds: accept
  - drives: review
  - by: unknown agent (hc t14z)
- 2026-12-06T16:09:39Z · direct-native-write · accept → accept · swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder's lifecycle records changed outside Chough: state.json changed, verification.json changed, verification-attempts.json changed; state stays verifying ^t-d99a19
  - native_change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
  - revision: 249343df44814b679328f25db7bbd100ac52d174
  - direct_write:
    - change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
    - files:
      - state.json: changed
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t14z)
- 2026-12-06T16:09:39Z · gate-closed · accept → accept · Implementation review of swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder (PR #99) ^t-04dffa
  - native_change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
  - revision: 249343df44814b679328f25db7bbd100ac52d174
  - relayed_by:
    - decided_by: leif
    - words: Yes
    - where: pi chat (pi harness session t14z), 2026-12-06: Leif's reply 'Yes' confirming the accept decision for the DeepSeek seat swap (PR #99)
    - recorded_by: pi-t14z
    - summary_digest: 70345d1a0a3e70957b8d1dd66c9fcf2cbbbc6bf1401a54cde57e6606bfd6bfe9
    - list: 031c2f434ca5
    - native: specsync change review swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
    - actor: 0xLeif
  - by: unknown agent (hc t14z)
- 2026-12-06T16:09:39Z · advance · accept → done · native:archived ^t-ea6384
  - native_change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
  - gate: native:archived
  - revision: 249343df44814b679328f25db7bbd100ac52d174
  - by: unknown agent (hc t14z)
