---
kind: session
id: 2026-12-06-t14z-stranger-accuracy
aliases: [t14z-stranger-accuracy]
objective: "Stranger-facing accuracy slice from Grok's recheck: README install section states the truth about public vs private, and specs/package/testing.md matches Package.swift (HTTPS exact pins + in-repo RuneCore path package). New branch from current main. No history rewrite, no visibility change, PR #99 untouched."
stage: accept
stage_status: archived
iteration: 1
native_change: stranger-facing-install-and-package-testing-accuracy
criteria: [TOB-1, TOB-2]
observations: [2026-12-06-swift-test-full-suite-at-the-stranger-accuracy-head-552]
closed: 2026-12-06
outcome: done
---
# Stranger-facing accuracy slice from Grok's recheck: README install section states the truth about public vs private, and specs/package/testing.md matches Package.swift (HTTPS exact pins + in-repo RuneCore path package). New branch from current main. No history rewrite, no visibility change, PR #99 untouched.

## Goal

Stranger-facing accuracy slice from Grok's recheck: README install section states the truth about public vs private, and specs/package/testing.md matches Package.swift (HTTPS exact pins + in-repo RuneCore path package). New branch from current main. No history rewrite, no visibility change, PR #99 untouched.

## Where it stands

## Decisions and why

- leif decided "Scope approval: start the deepseek-worker for the stranger-accuracy slice (README install truth + testing.md QA alignment) on branch stranger-accuracy, per ruling A": "yes" (pi chat (pi harness session t14z), 2026-12-06: Leif's reply 'yes' to the orchestrator's question: 'Do you approve extending the stranger-accuracy change to also amend REQ-pkg-2 → REQ-package-2…?'); recorded by pi-t14z; a relayed claim, not authenticated

## What was verified

- swift test full suite at the stranger-accuracy head: 552 executed, 1 skipped, 0 failures, ~98s. Covers the package module (manifest parses, products compile). Also specsync check exit 0 (100% LOC coverage). ^2026-12-06-swift-test-full-suite-at-the-stranger-accuracy-head-552

## Bugs

None.

## Open threads

## Timeline

- 2026-12-06T16:50:25Z · start · intent → intent · t14z-stranger-accuracy ^t-c0ad66
  - revision: 7eefdb22dcfd9994199c6ab047ef56921f224a4b
  - by: unknown agent (hc t14z)
- 2026-12-06T16:51:04Z · advance · intent → design ·  ^t-a27349
  - revision: e658f5723d77d9d02df4f0ae495face8d90e516a
  - by: unknown agent (hc t14z)
- 2026-12-06T16:51:11Z · advance · design → plan ·  ^t-ad0d04
  - revision: e658f5723d77d9d02df4f0ae495face8d90e516a
  - by: unknown agent (hc t14z)
- 2026-12-06T16:56:45Z · advance · plan → build · native:verifying ^t-dcdfc4
  - native_change: stranger-facing-install-and-package-testing-accuracy
  - gate: native:verifying
  - revision: e9c99e83cc83457d93b27597d932da4b24391289
  - by: unknown agent (hc t14z)
- 2026-12-06T16:56:58Z · gate-opened · build → build · Scope approval: start the deepseek-worker for the stranger-accuracy slice (README install truth + testing.md QA alignment) on branch stranger-accuracy, per ruling A ^t-f2ac5f
  - native_change: stranger-facing-install-and-package-testing-accuracy
  - revision: e9c99e83cc83457d93b27597d932da4b24391289
  - holds: build
  - drives: none
  - by: unknown agent (hc t14z)
- 2026-12-06T17:51:56Z · direct-native-write · build → build · stranger-facing-install-and-package-testing-accuracy's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification.json changed, verification-attempts.json changed; state stays verifying ^t-db1b08
  - native_change: stranger-facing-install-and-package-testing-accuracy
  - revision: 14778a93ca58261427162c647204085bffad7a2b
  - direct_write:
    - change: stranger-facing-install-and-package-testing-accuracy
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t14z)
- 2026-12-06T17:51:56Z · gate-closed · build → build · Scope approval: start the deepseek-worker for the stranger-accuracy slice (README install truth + testing.md QA alignment) on branch stranger-accuracy, per ruling A ^t-b55b4a
  - native_change: stranger-facing-install-and-package-testing-accuracy
  - revision: 14778a93ca58261427162c647204085bffad7a2b
  - relayed_by:
    - decided_by: leif
    - words: yes
    - where: pi chat (pi harness session t14z), 2026-12-06: Leif's reply 'yes' to the orchestrator's question: 'Do you approve extending the stranger-accuracy change to also amend REQ-pkg-2 → REQ-package-2…?'
    - recorded_by: pi-t14z
  - by: unknown agent (hc t14z)
- 2026-12-06T17:52:00Z · advance · build → test · native:verifying ^t-050717
  - native_change: stranger-facing-install-and-package-testing-accuracy
  - gate: native:verifying
  - revision: 14778a93ca58261427162c647204085bffad7a2b
  - by: unknown agent (hc t14z)
- 2026-12-06T17:52:00Z · advance · test → accept · native:verifying ^t-efaf50
  - native_change: stranger-facing-install-and-package-testing-accuracy
  - gate: native:verifying
  - revision: 14778a93ca58261427162c647204085bffad7a2b
  - by: unknown agent (hc t14z)

Closed 2026-12-06: done.

## Receipts

```yaml
receipts:
  - id: 2026-12-06-swift-test-full-suite-at-the-stranger-accuracy-head-552
    claim: "swift test full suite at the stranger-accuracy head: 552 executed, 1 skipped, 0 failures, ~98s. Covers the package module (manifest parses, products compile). Also specsync check exit 0 (100% LOC coverage)."
    result: passed
    revision: 670bd59213697651b47ec6f838cb692e74b44545
    environment: tob @ 670bd592, branch stranger-accuracy, macOS, Xcode 26.3
    content: fb8a1f46251cd58a22719a8f9ff495d83456016aa31b5e4105085936299965f4
    criteria: TOB-1
    requirements: REQ-package-3
    observed: 2026-12-06T17:30:11Z
    actor: unknown agent (hc t14z)
```
