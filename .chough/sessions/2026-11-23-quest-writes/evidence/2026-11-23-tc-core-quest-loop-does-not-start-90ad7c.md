---
kind: evidence
id: 2026-11-23-tc-core-quest-loop-does-not-start-90ad7c
aliases: []
claim: "Ran swift test --filter QuestTests --filter testLoopPrintsGoalAndOpenSubquestWithoutStartingAnAgent for TC-core-quest-loop-does-not-start: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-core-quest-loop-does-not-start]
case_digest: [60142dd852f85d29d2e20256d749add8848056b43b3529b7f8b2b9b9498acc1b]
command:
  - swift
  - test
  - "--filter"
  - QuestTests
  - "--filter"
  - testLoopPrintsGoalAndOpenSubquestWithoutStartingAnAgent
exit_code: 0
duration_seconds: 1
revision: 6522c8437b02a7c4ff008ad15aa3465dbe224f01
content: f95f2d7a5236087b810a546b4493efb1060bf7fbd4c78f74eeb3838a902bfb25
environment: local
fingerprint: sha256:0de35f89b7022879f9faeaa9027756e6eb2c6bd35f0c8f10ac93a85961989255
criteria: [TOB-1, TOB-2, TOB-8]
requirements: [REQ-core-18]
contracts: [specs/core/core.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T04:56:28Z
actor:
  - terminal: t14g
---
**Ran swift test --filter QuestTests --filter testLoopPrintsGoalAndOpenSubquestWithoutStartingAnAgent for TC-core-quest-loop-does-not-start: passed (exit 0).**

Recorded as passed in local at revision 6522c8437b02, observed 2026-11-23T04:56:28Z. The raw log stays in the machine-local store.
