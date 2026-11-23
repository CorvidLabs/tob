---
kind: evidence
id: 2026-11-23-tc-image-comfyui-http400-node-errors
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testQueuePromptDecodesNodeErrorsFromHTTP400 for TC-image-comfyui-http400-node-errors: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-http400-node-errors]
case_digest: [a8677c41ee560474e817cb1e16cc60c5d9ea04a03bf8c97c634eba827973e07d]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testQueuePromptDecodesNodeErrorsFromHTTP400
exit_code: 0
duration_seconds: 28
revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
content: 8b51b93b99fd5a77bf2fb4fd8ef603c870f97f831ebf603dd385b92be349be5e
environment: local
fingerprint: sha256:0f04900250df6e37e374d252444fcf7f56cc1579621056b657b279483eba7a06
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T00:36:40Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testQueuePromptDecodesNodeErrorsFromHTTP400 for TC-image-comfyui-http400-node-errors: passed (exit 0).**

Recorded as passed in local at revision 15e5035910b6, observed 2026-11-23T00:36:40Z. The raw log stays in the machine-local store.
