---
kind: evidence
id: 2026-11-23-tc-core-quest-side-does-not-replace-c31693
aliases: []
claim: "Ran swift test --filter QuestTests --filter testSideQuestDoesNotReplaceTheMainQuest for TC-core-quest-side-does-not-replace: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-core-quest-side-does-not-replace]
case_digest: [e16a11fbb4ef4956fc057206e5a874eb42de222a29b93ec3c9276d0c087f557d]
command: [swift, test, --filter, QuestTests, --filter, testSideQuestDoesNotReplaceTheMainQuest]
exit_code: 0
duration_seconds: 3
revision: 87bdc66767d2543b9298f8569c92d01f151d813d
content: 375d89bfb25790818c9ca0182af7f8ca8009f8f435974b883c2eb7c438afc877
environment: local
fingerprint: sha256:0d5fcf7789b0cbb4d0c75eee8791574e935d28b5cc45e3f21e777890a363cbf8
criteria: [TOB-1, TOB-2, TOB-8]
requirements: [REQ-core-18]
contracts: [specs/core/core.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T16:00:32Z
actor:
  - terminal: t14g
---
**Ran swift test --filter QuestTests --filter testSideQuestDoesNotReplaceTheMainQuest for TC-core-quest-side-does-not-replace: passed (exit 0).**

Recorded as passed in local at revision 87bdc66767d2, observed 2026-11-23T16:00:32Z. The raw log stays in the machine-local store.
