---
kind: session
id: 2026-12-02-2026-12-02-stranger-first-onboard
aliases: [2026-12-02-stranger-first-onboard]
objective: "Implement the approved SpecSync change 'stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a' (Leif approved 2026-11-30): T1 tob onboard command, T2 help/usage/error-hint generated from command definitions + help==registered-surface test, T3 stranger-test pass 1. Per the change's tasks.md."
intent_scope: ""
modules: []
stage: intent
stage_status: active
iteration: 1
callers: []
native_change: rune-backend-shalls-agent-verbs-default-timeout-kill
pr: ""
criteria: []
requirements: [REQ-core-43, REQ-core-44]
cases: []
design: []
files: []
observations: []
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: worker implements T1-T7
---
# Implement the approved SpecSync change 'stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a' (Leif approved 2026-11-30): T1 tob onboard command, T2 help/usage/error-hint generated from command definitions + help==registered-surface test, T3 stranger-test pass 1. Per the change's tasks.md.

## Goal

Implement the approved SpecSync change 'stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a' (Leif approved 2026-11-30): T1 tob onboard command, T2 help/usage/error-hint generated from command definitions + help==registered-surface test, T3 stranger-test pass 1. Per the change's tasks.md.

## Where it stands

## Decisions and why

## What was verified

## Open threads

## Timeline

- 2026-12-02T16:57:39Z · start · intent → intent · 2026-12-02-stranger-first-onboard ^t-4cfc1c
  - revision: d8c8fe12a463b2b37ff491636963578573a2cfd9
  - by: unknown agent (hc t14z)
- 2026-12-02T23:58:48Z · advance · intent → design ·  ^t-5fa8d5
  - native_change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
  - revision: d54eb5a49a14c3d8d72201d3ef79a300eeb6e1f2
  - by: unknown agent (hc t14z)
- 2026-12-02T23:58:48Z · advance · design → plan ·  ^t-14737a
  - native_change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
  - revision: d54eb5a49a14c3d8d72201d3ef79a300eeb6e1f2
  - by: unknown agent (hc t14z)
- 2026-12-02T23:58:56Z · advance · plan → build · native:verifying ^t-ac7f61
  - native_change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
  - gate: native:verifying
  - revision: d54eb5a49a14c3d8d72201d3ef79a300eeb6e1f2
  - by: unknown agent (hc t14z)
- 2026-12-03T08:26:19Z · direct-native-write · build → build · stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a's lifecycle records changed outside Chough: state.json removed, approvals.json removed, verification.json removed, verification-attempts.json removed; state verifying → none ^t-d746cf
  - native_change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
  - revision: 0832d05b81eb983dc2b1bcf8f3e94f3836cf57d6
  - direct_write:
    - change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
    - files:
      - state.json: removed
      - approvals.json: removed
      - verification.json: removed
      - verification-attempts.json: removed
    - before_state: verifying
    - after_state: none
  - by: unknown agent (hc t14z)
- 2026-12-03T08:26:19Z · reset · build → intent · the stranger-first native change is archived and merged (PR #70, commit 71e5cd9); new cycle: close REQ-core-42's unwritten SHALLs on the rune port per corvid-agent's PR #74 review (Leif chose 'Implement fully') ^t-784b70
  - native_change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
  - revision: 0832d05b81eb983dc2b1bcf8f3e94f3836cf57d6
  - refresh: intent: HI criteria and FRD; append new criteria, never rewrite approved ones, design: canonical prototype and companion; their human approval covers the old version, plan: native definition; scope or contract changes need native reapproval, build: implementation against the current definition, native: the definition is archived; changing intent, contract, acceptance criteria or scope needs native reapproval. Follow `specsync change status stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a`; Chough does not change native state.
  - by: unknown agent (hc t14z)
