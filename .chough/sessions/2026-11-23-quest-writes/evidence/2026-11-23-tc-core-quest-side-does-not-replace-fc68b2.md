---
kind: evidence
id: 2026-11-23-tc-core-quest-side-does-not-replace-fc68b2
aliases: []
claim: "Ran cargo test --locked --test QuestTests -- --exact testSideQuestDoesNotReplaceTheMainQuest for TC-core-quest-side-does-not-replace: not-run (exit 101, tests run 0)."
result: not-run
evidence_kind: product-test
method: automated
track: functional
case: [TC-core-quest-side-does-not-replace]
case_digest: [f1be67c9368f4df6e76f1dbe5a88c3bc25d2395bed7c5591c42f0abee8ca4352]
command:
  - cargo
  - test
  - "--locked"
  - "--test"
  - QuestTests
  - "--"
  - "--exact"
  - testSideQuestDoesNotReplaceTheMainQuest
exit_code: 101
tests_run: 0
duration_seconds: 0
revision: 6522c8437b02a7c4ff008ad15aa3465dbe224f01
content: f95f2d7a5236087b810a546b4493efb1060bf7fbd4c78f74eeb3838a902bfb25
environment: local
fingerprint: sha256:e053c166237e096bf7c2fbb6131b596d568641e5cb5bd4c5f45ba92c17f637cd
criteria: [TOB-1, TOB-2, TOB-8]
requirements: [REQ-core-18]
contracts: [specs/core/core.spec.md]
limitations:
  - "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior"
  - inherited environment variables were not recorded
observed: 2026-11-23T04:56:11Z
actor:
  - terminal: t14g
---
**Ran cargo test --locked --test QuestTests -- --exact testSideQuestDoesNotReplaceTheMainQuest for TC-core-quest-side-does-not-replace: not-run (exit 101, tests run 0).**

Recorded as not-run in local at revision 6522c8437b02, observed 2026-11-23T04:56:11Z. The raw log stays in the machine-local store.
