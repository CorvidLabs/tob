---
kind: session
id: 2026-11-22-ship-010
aliases: [ship-010]
objective: Ship tob 0.1.0 under Chough
intent_scope: TOB
modules: [core, omlx, dashboard, image, pi, vault, package]
stage: plan
stage_status: active
iteration: 1
callers: []
native_change: adopt-chough-0-6-3
pr: ""
criteria: [TOB-1, TOB-2, TOB-3, TOB-4, TOB-5, TOB-6, TOB-7, TOB-8, TOB-9]
requirements: []
cases: []
design: []
files: []
observations: []
bugs: []
blockers: []
waiting_on_human:
  - gate: Scope approval of adopt-chough-0-6-3
    holds: plan
    drives: approve
    opened: 2026-11-22T03:40:19Z
run_consents: []
next: Waiting for scope approval of adopt-chough-0-6-3
---
# Ship tob 0.1.0 under Chough

## Goal

Ship tob 0.1.0 under Chough

## Where it stands

## Decisions and why

## What was verified

## Open threads

- The notes command reads Leif's personal vault, which under the one-vault design becomes his people folder for himself, contradicting REQ-vault-5: retire the notes command into the future vault command, or make it refuse when run by an agent?
- The status, doctor, and notes-read-missing commands exit 0 on failure, contradicting TOB-6: keep today's behaviour as recorded in the baseline contracts, or fix the exit codes in a later change?

## Timeline

- 2026-11-22T03:27:18Z · start · intent → intent · Ship tob 0.1.0 under Chough ^t-ce55e3
  - revision: 70c82bd1046e36f881b05cc32cb1d04e1394ff2a
  - by: unknown agent (hc t12f)
- 2026-11-22T03:28:09Z · advance · intent → design ·  ^t-a01fd9
  - revision: 32a16d93da6158e42178909779296fe96a91f20d
  - by: unknown agent (hc t12f)
- 2026-11-22T03:28:10Z · skip · design → plan · no visual change: CLI and records adoption only ^t-777ef6
  - revision: 32a16d93da6158e42178909779296fe96a91f20d
  - by: unknown agent (hc t12f)
- 2026-11-22T03:40:19Z · gate-opened · plan → plan · Scope approval of adopt-chough-0-6-3 ^t-71e0af
  - native_change: adopt-chough-0-6-3
  - revision: aad188118824f4d7b78b3ef3516d3116a08179b8
  - holds: plan
  - drives: approve
  - by: unknown agent (hc t12f)
