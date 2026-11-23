---
kind: evidence
id: 2026-11-23-tc-core-quest-side-does-not-replace-f5181d
aliases: []
claim: "Ran swift test --filter QuestTests --filter testSideQuestDoesNotReplaceTheMainQuest for TC-core-quest-side-does-not-replace: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-core-quest-side-does-not-replace]
case_digest: [fef6b99eb950fd0208678239e946bc10be7cc6f534cc6ddf0f14bc4361acb85e]
command: [swift, test, --filter, QuestTests, --filter, testSideQuestDoesNotReplaceTheMainQuest]
exit_code: 0
duration_seconds: 1
revision: 6522c8437b02a7c4ff008ad15aa3465dbe224f01
content: f95f2d7a5236087b810a546b4493efb1060bf7fbd4c78f74eeb3838a902bfb25
environment: local
fingerprint: sha256:5c7dbf9b4cb649525079054b76e8ed45f34539eb83329ed94f0e0ead4251f5cf
criteria: [TOB-1, TOB-2, TOB-8]
requirements: [REQ-core-18]
contracts: [specs/core/core.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T04:56:27Z
actor:
  - terminal: t14g
---
**Ran swift test --filter QuestTests --filter testSideQuestDoesNotReplaceTheMainQuest for TC-core-quest-side-does-not-replace: passed (exit 0).**

Recorded as passed in local at revision 6522c8437b02, observed 2026-11-23T04:56:27Z. The raw log stays in the machine-local store.
