---
kind: evidence
id: 2026-11-22-tc-image-comfyui-workflow-wiring-379340
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testTextToImageWorkflowBuildsForEverySupportedModel for TC-image-comfyui-workflow-wiring: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-workflow-wiring]
case_digest: [f71c8614c3726a38f8117a598e44b9bfca849f06e88b5b3516fc99cb3fb47252]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testTextToImageWorkflowBuildsForEverySupportedModel
exit_code: 0
duration_seconds: 14
revision: 01753dc955516524d7a7a697b3caa93c96cd3299
content: 792f038dc8f57b0f7f59883eb112df81008778126d73b05394f406719610a4dc
environment: local
fingerprint: sha256:eaffc5c761c9e05242c153b84ce9c3751e8ec9957940a806f3dfafdcd436b430
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T20:27:58Z
actor:
  - terminal: t143
---
**Ran swift test --filter ComfyUITests --filter testTextToImageWorkflowBuildsForEverySupportedModel for TC-image-comfyui-workflow-wiring: passed (exit 0).**

Recorded as passed in local at revision 01753dc95551, observed 2026-11-22T20:27:58Z. The raw log stays in the machine-local store.
