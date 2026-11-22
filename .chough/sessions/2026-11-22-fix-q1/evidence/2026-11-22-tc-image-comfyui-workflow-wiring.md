---
kind: evidence
id: 2026-11-22-tc-image-comfyui-workflow-wiring
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testTextToImageWorkflowLoadsSD15WithTheCheckpoint for TC-image-comfyui-workflow-wiring: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-workflow-wiring]
case_digest: [62747f5f837d39abdd20db6f2196b9bb8bc83ae75c66943fc9327f4d9cd9bdd1]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testTextToImageWorkflowLoadsSD15WithTheCheckpoint
exit_code: 0
duration_seconds: 30
revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
content: 23290e6dabfabecca1a59128cf52d1c1d49522c7612e2880d5c1e6df57bfe647
environment: local
fingerprint: sha256:2f8dfbc93e473a8fa2f7ef77399722dea38f7f15c5fd72acbef3e3484dd9734d
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T23:32:46Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testTextToImageWorkflowLoadsSD15WithTheCheckpoint for TC-image-comfyui-workflow-wiring: passed (exit 0).**

Recorded as passed in local at revision 7b49796a078b, observed 2026-11-22T23:32:46Z. The raw log stays in the machine-local store.
