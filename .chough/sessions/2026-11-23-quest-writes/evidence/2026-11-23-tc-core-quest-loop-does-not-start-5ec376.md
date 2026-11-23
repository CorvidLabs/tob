---
kind: evidence
id: 2026-11-23-tc-core-quest-loop-does-not-start-5ec376
aliases: []
claim: "Ran swift test --filter QuestTests --filter testLoopPrintsGoalAndOpenSubquestWithoutStartingAnAgent for TC-core-quest-loop-does-not-start: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-core-quest-loop-does-not-start]
case_digest: [0a16fcbd97da4d2829de775a826a11edaa2401bf3407107e6c964955599fab21]
command:
  - swift
  - test
  - "--filter"
  - QuestTests
  - "--filter"
  - testLoopPrintsGoalAndOpenSubquestWithoutStartingAnAgent
exit_code: 0
duration_seconds: 1
revision: 87bdc66767d2543b9298f8569c92d01f151d813d
content: 375d89bfb25790818c9ca0182af7f8ca8009f8f435974b883c2eb7c438afc877
environment: local
fingerprint: sha256:5d585874298d646efbb60b358462ad3d6008b981ae59d75dee7cdda7835d6fae
criteria: [TOB-1, TOB-2, TOB-8]
requirements: [REQ-core-18]
contracts: [specs/core/core.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T16:00:34Z
actor:
  - terminal: t14g
---
**Ran swift test --filter QuestTests --filter testLoopPrintsGoalAndOpenSubquestWithoutStartingAnAgent for TC-core-quest-loop-does-not-start: passed (exit 0).**

Recorded as passed in local at revision 87bdc66767d2, observed 2026-11-23T16:00:34Z. The raw log stays in the machine-local store.
