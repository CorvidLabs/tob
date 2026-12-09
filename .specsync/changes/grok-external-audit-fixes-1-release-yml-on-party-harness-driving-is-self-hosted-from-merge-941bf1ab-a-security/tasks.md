---
change: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security
artifact: tasks
---

# Tasks

- [x] G1: release.yml back to macos-15 on this branch; comment fixed; rg
  verified.
- [x] G2: hosted-runner guard job in ci.yml (fails on non-macos-15
  release.yml; fails on public+any-self-hosted).
- [x] G3: DaemonRune socket hardening (getpeereid failure closes; chmod
  failure throws) + second-process persistence test.
- [x] G4: approval-binding + verification-evidence standards recorded
  (requirement text here; tool-layer follow-up ticketed).
- [x] G5: one-writer-per-checkout refusal in tob harness run + tests.
- [x] G6: full suite green; lint clean; evidence with raw swift test summary
  + SHA + exit code in testing.md.
