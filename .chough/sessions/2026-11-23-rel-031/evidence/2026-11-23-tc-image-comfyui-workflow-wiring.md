---
kind: evidence
id: 2026-11-23-tc-image-comfyui-workflow-wiring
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
duration_seconds: 31
revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
content: 8b51b93b99fd5a77bf2fb4fd8ef603c870f97f831ebf603dd385b92be349be5e
environment: local
fingerprint: sha256:2c9f1607b501358f835c13ffb1fa1e1aa4548d04efc45d670193c35041eb1f2b
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T00:33:46Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testTextToImageWorkflowLoadsSD15WithTheCheckpoint for TC-image-comfyui-workflow-wiring: passed (exit 0).**

Recorded as passed in local at revision 15e5035910b6, observed 2026-11-23T00:33:46Z. The raw log stays in the machine-local store.
