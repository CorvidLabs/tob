---
kind: session
id: 2026-11-22-ship-010
aliases: [ship-010]
objective: Ship tob 0.1.0 under Chough
intent_scope: TOB
modules: [core, omlx, dashboard, image, pi, vault, package]
stage: done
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
observations:
  - 2026-11-22-specsync-check-passes-for-all-7-module-contracts-7-specs
  - 2026-11-22-chough-skill-status-reports-the-installed-bundle-current-for
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
---
# Ship tob 0.1.0 under Chough

## Goal

Ship tob 0.1.0 under Chough

## Where it stands

- 7 module contracts drafted (Qwen3.8 writer) and test maps filled (Flint worker); merged fbb9245..dffd25e
- SpecSync SDD adopted, chough init done, sdd.json verification ignores set (chough doctor: 0 findings)
- Scope approval of adopt-chough-0-6-3 closed by Leif via the lead's relay; native change approved then verified (specsync change check --commit exit 0, commits 3bd245f/7e47116)
- Both open questions resolved by Leif: notes command retires into the future vault command; exit-code fix is a later change

## Decisions and why

- 0xLeif decided "Scope approval of adopt-chough-0-6-3": "Approve the scope" (Claude Code session with Claude, 2026-11-21 about 8:45 PM MST: Leif's answer to the multiple-choice scope question (adopt Chough 0.6.3 in tob with records and tooling only, no product code)); recorded by Claude (Claude Code, hc t91); a relayed claim, not authenticated; ran specsync change approve adopt-chough-0-6-3 as 0xLeif
- 0xLeif decided "Review of adopt-chough-0-6-3 (implementation review)": "Accept and ship it" (Claude Code session with Claude, 2026-11-21 about 8:55 PM MST: Leif's answer to the multiple-choice review question; in the same answer set he confirmed the earlier relayed words ("Approve the scope" and the two open-question answers) were his own ("Yes, those were mine")); recorded by Claude (Claude Code, hc t91); a relayed claim, not authenticated; ran specsync change review adopt-chough-0-6-3 as 0xLeif with verdict pass

## What was verified

- [specsync check passes for all 7 module contracts: 7 specs checked, 0 failed; file coverage 11/11; LOC coverage 3334/3334. This is the structural verification the adoption change relies on; the contracts are the new baseline.](evidence/2026-11-22-specsync-check-passes-for-all-7-module-contracts-7-specs.md)
- [chough skill status reports the installed bundle current for both hosts (openai and claude); the workflow skill is installed and current for the session's hosts](evidence/2026-11-22-chough-skill-status-reports-the-installed-bundle-current-for.md)

## Open threads

- The notes command reads Leif's personal vault, which under the one-vault design becomes his people folder for himself, contradicting REQ-vault-5: retire the notes command into the future vault command, or make it refuse when run by an agent? (resolved: Leif chose 'Retire it into tob vault (Recommended)' (relayed and recorded by Claude, hc t91, 2026-11-22 from Leif's multiple-choice answer of 2026-11-21 ~8:45 PM MST; the retirement rides with the tob vault change, not this one))
- The status, doctor, and notes-read-missing commands exit 0 on failure, contradicting TOB-6: keep today's behaviour as recorded in the baseline contracts, or fix the exit codes in a later change? (resolved: Leif chose 'Fix in a later change (Recommended)' (relayed and recorded by Claude, hc t91, 2026-11-22 from Leif's multiple-choice answer of 2026-11-21 ~8:45 PM MST; not implemented in this change))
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
- 2026-11-22T03:42:46Z · advance · build → test · native:verifying ^t-6f217c
  - native_change: adopt-chough-0-6-3
  - gate: native:verifying
  - revision: 42a4cf20f3bfd1a34aabd31d31f8a37c9de8b43f
  - by: unknown agent (hc t12f)
- 2026-11-22T03:43:11Z · advance · test → accept · native:verifying ^t-cd86d3
  - native_change: adopt-chough-0-6-3
  - gate: native:verifying
  - revision: 5b7afa69adedc1a1eea6d0f9fbc6ecabf019287d
  - by: unknown agent (hc t12f)
- 2026-11-22T03:50:46Z · gate-opened · accept → accept · Review of adopt-chough-0-6-3 (implementation review) ^t-9164d4
  - native_change: adopt-chough-0-6-3
  - revision: 05b056c11859c4a555c6852b6890176044372b31
  - holds: accept
  - drives: review
  - by: unknown agent (hc t12f)
- 2026-11-22T03:51:48Z · gate-closed · accept → accept · Review of adopt-chough-0-6-3 (implementation review) ^t-f3288b
  - native_change: adopt-chough-0-6-3
  - revision: ef5ae63589558fc71cc30d56aa648cc1e0f724e1
  - relayed_by:
    - decided_by: 0xLeif
    - words: Accept and ship it
    - where: Claude Code session with Claude, 2026-11-21 about 8:55 PM MST: Leif's answer to the multiple-choice review question; in the same answer set he confirmed the earlier relayed words ("Approve the scope" and the two open-question answers) were his own ("Yes, those were mine")
    - recorded_by: Claude (Claude Code, hc t91)
    - native: specsync change review adopt-chough-0-6-3
    - actor: 0xLeif
  - by: claude-code (hc t91)
- 2026-11-22T03:51:49Z · advance · accept → done · native:archived ^t-f46b4a
  - native_change: adopt-chough-0-6-3
  - gate: native:archived
  - revision: ef5ae63589558fc71cc30d56aa648cc1e0f724e1
  - by: claude-code (hc t91)
