---
kind: session
id: 2026-11-22-ship-010
aliases: [ship-010]
objective: Ship tob 0.1.0 under Chough
intent_scope: TOB
modules: [core, omlx, dashboard, image, pi, vault, package]
stage: build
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
waiting_on_human: []
run_consents: []
next: Continue build
---
# Ship tob 0.1.0 under Chough

## Goal

Ship tob 0.1.0 under Chough

## Where it stands

## Decisions and why

- 0xLeif decided "Scope approval of adopt-chough-0-6-3": "Approve the scope" (Claude Code session with Claude, 2026-11-21 about 8:45 PM MST: Leif's answer to the multiple-choice scope question (adopt Chough 0.6.3 in tob with records and tooling only, no product code)); recorded by Claude (Claude Code, hc t91); a relayed claim, not authenticated; ran specsync change approve adopt-chough-0-6-3 as 0xLeif

## What was verified

## Open threads

- The notes command reads Leif's personal vault, which under the one-vault design becomes his people folder for himself, contradicting REQ-vault-5: retire the notes command into the future vault command, or make it refuse when run by an agent?
- The status, doctor, and notes-read-missing commands exit 0 on failure, contradicting TOB-6: keep today's behaviour as recorded in the baseline contracts, or fix the exit codes in a later change?
- What happens to tob notes, which reads Leif's personal vault (people/leif under the one-vault design) and so conflicts with REQ-vault-5? (resolved: Leif, 2026-11-21 (multiple choice, Claude Code): "Retire it into tob vault (Recommended)")
- When do tob status, tob doctor and tob notes read <missing> start exiting non-zero on failure, per TOB-6? (resolved: Leif, 2026-11-21 (multiple choice, Claude Code): "Fix in a later change (Recommended)")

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
- 2026-11-22T03:41:34Z · direct-native-write · plan → plan · adopt-chough-0-6-3's lifecycle records changed outside Chough: state.json changed; state stays draft ^t-48f09c
  - native_change: adopt-chough-0-6-3
  - revision: 1d6520248f218ab156d71cfe2818f512f791f814
  - direct_write:
    - change: adopt-chough-0-6-3
    - files:
      - state.json: changed
    - before_state: draft
    - after_state: draft
  - by: claude-code (hc t91)
- 2026-11-22T03:41:34Z · gate-closed · plan → plan · Scope approval of adopt-chough-0-6-3 ^t-47b61f
  - native_change: adopt-chough-0-6-3
  - revision: 1d6520248f218ab156d71cfe2818f512f791f814
  - relayed_by:
    - decided_by: 0xLeif
    - words: Approve the scope
    - where: Claude Code session with Claude, 2026-11-21 about 8:45 PM MST: Leif's answer to the multiple-choice scope question (adopt Chough 0.6.3 in tob with records and tooling only, no product code)
    - recorded_by: Claude (Claude Code, hc t91)
    - native: specsync change approve adopt-chough-0-6-3
    - actor: 0xLeif
  - by: claude-code (hc t91)
- 2026-11-22T03:42:10Z · direct-native-write · plan → plan · adopt-chough-0-6-3's lifecycle records changed outside Chough: state.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-fa64f0
  - native_change: adopt-chough-0-6-3
  - revision: 7e47116aa57b48966d76e5739b4f5e38e160a378
  - direct_write:
    - change: adopt-chough-0-6-3
    - files:
      - state.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t12f)
- 2026-11-22T03:42:10Z · advance · plan → build · native:verifying ^t-fec4d1
  - native_change: adopt-chough-0-6-3
  - gate: native:verifying
  - revision: 7e47116aa57b48966d76e5739b4f5e38e160a378
  - by: unknown agent (hc t12f)
