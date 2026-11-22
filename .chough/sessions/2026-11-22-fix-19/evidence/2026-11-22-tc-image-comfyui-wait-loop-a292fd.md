---
kind: evidence
id: 2026-11-22-tc-image-comfyui-wait-loop-a292fd
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testWaitForPromptReportsSuccessAfterRetriesAndTimesOut for TC-image-comfyui-wait-loop: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-wait-loop]
case_digest: [4e33e523edb1b4003cae2d764f2dd99df215fa719470375d8a342a1b4f3afd9f]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testWaitForPromptReportsSuccessAfterRetriesAndTimesOut
exit_code: 0
duration_seconds: 12
revision: 01753dc955516524d7a7a697b3caa93c96cd3299
content: 792f038dc8f57b0f7f59883eb112df81008778126d73b05394f406719610a4dc
environment: local
fingerprint: sha256:f6bb57be5b5b49277417e4f4c97be31fcf034c54ea3949dc97c4ca3ec44d9512
criteria: [TOB-2, TOB-6]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T20:28:23Z
actor:
  - terminal: t143
---
**Ran swift test --filter ComfyUITests --filter testWaitForPromptReportsSuccessAfterRetriesAndTimesOut for TC-image-comfyui-wait-loop: passed (exit 0).**

Recorded as passed in local at revision 01753dc95551, observed 2026-11-22T20:28:23Z. The raw log stays in the machine-local store.
