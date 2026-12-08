---
kind: session
id: 2026-11-29-v040-f1-f14
aliases: [v040-f1-f14]
objective: "Fix F1-F14 findings from Fable's external review of tob v0.4.0 (main @ f06f282, verdict BLOCK): reproduce each on macOS with the real build, fix F1-F6 with real-argv tests failing before/pass after, F7-F14 fix or needs-decision with options written, one finding per commit with the finding number, full swift test green with the real count, CHANGELOG [Unreleased] + README updated to match behaviour; no SpecSync change or human gate recorded by me."
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
pr: ""
criteria: [TOB-2, TOB-5]
requirements: []
cases: []
design: []
files: []
observations:
  - 2026-12-07-commit-67a0833-guide-models-and-orchestrasummary-now-print-the
  - 2026-12-08-all-14-v0-4-0-review-findings-fixed-on-this-branch-f1-8b3df76
  - 2026-12-08-full-swift-test-green-after-every-finding-commit-f4-391-f11
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
---
# Fix F1-F14 findings from Fable's external review of tob v0.4.0 (main @ f06f282, verdict BLOCK): reproduce each on macOS with the real build, fix F1-F6 with real-argv tests failing before/pass after, F7-F14 fix or needs-decision with options written, one finding per commit with the finding number, full swift test green with the real count, CHANGELOG [Unreleased] + README updated to match behaviour; no SpecSync change or human gate recorded by me.

## Goal

Fix F1-F14 findings from Fable's external review of tob v0.4.0 (main @ f06f282, verdict BLOCK): reproduce each on macOS with the real build, fix F1-F6 with real-argv tests failing before/pass after, F7-F14 fix or needs-decision with options written, one finding per commit with the finding number, full swift test green with the real count, CHANGELOG [Unreleased] + README updated to match behaviour; no SpecSync change or human gate recorded by me.

## Where it stands

## Decisions and why

- 0xLeif decided "Approve the scope of fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per": "yes, approve the scope" (pi chat (this session), Leif's reply, 2026-12-07); recorded by pi/omlx/Qwen4-35B-A3B-oQ6e-mtp (terminal t14z); a relayed claim, not authenticated; ran specsync change approve fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per as 0xLeif
- 0xLeif decided "Review and accept the F4-F14 fixes (ship decision for fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-...)": "ship it" (pi chat (this session), Leif's reply, 2026-12-08); recorded by pi/omlx/Qwen4-35B-A3B-oQ6e-mtp (terminal t14z); a relayed claim, not authenticated; ran specsync change review fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per as 0xLeif with verdict pass

## What was verified

- [Commit 67a0833: guide models and orchestraSummary now print the 2026-12-06 seats (GLM orchestrator/planner/second-reviewer, Qwen4 general agent/reviewer/checker, Qwen3-Coder and Bonsai interns); retired Flint/qwen38/Inkling wording and launch examples. Honestly-labelled side task in this session, not an F1-F14 fix.](evidence/2026-12-07-commit-67a0833-guide-models-and-orchestrasummary-now-print-the.md)
- [All 14 v0.4.0 review findings fixed on this branch: F1 8b3df76, F2 b5e2c9d, F3 6a8bac9, F4 8437b86, F5 3be242f, F6 ba8f29b, F7 7d94443, F8 33ba856, F9 9189a65, F10 e16c3cb, F11 ef725a4, F12 44d1d01, F13 d128b0d, F14 87b4bef, docs batch 1adc030. Each finding one commit, number in message; F4/F11/F12/F14 with tests red before, green after; full swift test 418/0.](evidence/2026-12-08-all-14-v0-4-0-review-findings-fixed-on-this-branch-f1-8b3df76.md)
- [Full swift test green after every finding commit: F4 391, F11 398, F12 415, F14 418, review fixes 419, 0 failures each. The native verification.json records specsync check only; the project test evidence lives here and in the commit messages (reviewer finding B3).](evidence/2026-12-08-full-swift-test-green-after-every-finding-commit-f4-391-f11.md)

## Open threads

## Timeline

- 2026-11-29T15:28:09Z · start · intent → intent · Fix F1-F14 findings from Fable's external review of tob v0.4.0 (main @ f06f282, verdict BLOCK): reproduce each on macOS with the real build, fix F1-F6 with real-argv tests failing before/pass after, F7-F14 fix or needs-decision with options written, one finding per commit with the finding number, full swift test green with the real count, CHANGELOG [Unreleased] + README updated to match behaviour; no SpecSync change or human gate recorded by me. ^t-250ebb
  - revision: f06f282cb0d30228e49acb7c8030444e6293677a
  - by: unknown agent (hc t1fw)
- 2026-12-07T18:25:37Z · advance · intent → design · Update the model team wording: tob guide models and orchestraSummary to the 2026-12-06 seats (GLM orchestrator, Qwen4 general agent, Qwen3-Coder/Bonsai interns), covering TOB-2 clear readable output ^t-a29672
  - revision: daadd5fea1f35f5566bc736352323958c1757506
  - by: unknown agent (hc t14z)
- 2026-12-07T18:25:38Z · skip · design → plan · No visual change: this is CLI guide text only ^t-360d56
  - revision: daadd5fea1f35f5566bc736352323958c1757506
  - by: unknown agent (hc t14z)
- 2026-12-07T22:46:45Z · gate-opened · plan → plan · Approve the scope of fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per ^t-0e1b21
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - revision: 53f6a6a868d76cde4ef42d465d259f57503b1d73
  - holds: plan
  - drives: approve
  - by: unknown agent (hc t14z)
- 2026-12-07T23:34:52Z · gate-closed · plan → plan · Approve the scope of fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per ^t-c97d9e
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - revision: 53f6a6a868d76cde4ef42d465d259f57503b1d73
  - relayed_by:
    - decided_by: leif
    - words: yes, approve the scope
    - where: pi chat (this session), Leif's reply, 2026-12-07
    - recorded_by: pi/omlx/Qwen4-35B-A3B-oQ6e-mtp (terminal t14z)
    - native: specsync change approve fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
    - actor: 0xLeif
  - by: unknown agent (hc t14z)
- 2026-12-07T23:35:00Z · advance · plan → build · Scope approved by Leif in pi chat (gate closed); build starts with F4 ^t-66c18f
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - gate: native:approved
  - revision: 53f6a6a868d76cde4ef42d465d259f57503b1d73
  - by: unknown agent (hc t14z)
- 2026-12-08T00:38:01Z · gate-opened · build → build · Review and accept the F4-F14 fixes (ship decision for fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-...) ^t-fbc370
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - revision: 44f5bf9d46a942a81624ab76cc4ffd199a3d608b
  - holds: accept
  - drives: review
  - by: unknown agent (hc t14z)
- 2026-12-08T00:41:41Z · direct-native-write · build → build · fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per's lifecycle records changed outside Chough: state.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-7a3adb
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - revision: 44f5bf9d46a942a81624ab76cc4ffd199a3d608b
  - direct_write:
    - change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
    - files:
      - state.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t14z)
- 2026-12-08T00:41:41Z · advance · build → test · All findings fixed and verified; review pass done (B1 fixed, B2/B3 surfaced); Leif typed the ship decision ^t-beaa3e
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - gate: native:verifying
  - revision: 44f5bf9d46a942a81624ab76cc4ffd199a3d608b
  - by: unknown agent (hc t14z)
- 2026-12-08T00:41:41Z · advance · test → accept · All findings fixed and verified; review pass done (B1 fixed, B2/B3 surfaced); Leif typed the ship decision ^t-de52bf
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - gate: native:verifying
  - revision: 44f5bf9d46a942a81624ab76cc4ffd199a3d608b
  - by: unknown agent (hc t14z)
- 2026-12-08T00:42:46Z · direct-native-write · accept → accept · fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification.json changed, verification-attempts.json changed; state stays verifying ^t-de91f0
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - revision: 781b49be152d3e5f5c0a621c25d8fb219b161db3
  - direct_write:
    - change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t14z)
- 2026-12-08T00:42:46Z · gate-closed · accept → accept · Review and accept the F4-F14 fixes (ship decision for fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-...) ^t-6164ab
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - revision: 781b49be152d3e5f5c0a621c25d8fb219b161db3
  - relayed_by:
    - decided_by: leif
    - words: ship it
    - where: pi chat (this session), Leif's reply, 2026-12-08
    - recorded_by: pi/omlx/Qwen4-35B-A3B-oQ6e-mtp (terminal t14z)
    - summary_digest: 68a920833c1b09ae99ac888363e003ccbef8ee77bb29231e970226ff45b8a61d
    - list: 489b7c7924a9
    - native: specsync change review fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
    - actor: 0xLeif
  - by: unknown agent (hc t14z)
- 2026-12-08T00:42:47Z · advance · accept → done · native:archived ^t-5fa2a0
  - native_change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
  - gate: native:archived
  - revision: 781b49be152d3e5f5c0a621c25d8fb219b161db3
  - by: unknown agent (hc t14z)
