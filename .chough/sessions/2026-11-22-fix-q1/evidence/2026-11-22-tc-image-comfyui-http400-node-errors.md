---
kind: evidence
id: 2026-11-22-tc-image-comfyui-http400-node-errors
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
revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
content: 23290e6dabfabecca1a59128cf52d1c1d49522c7612e2880d5c1e6df57bfe647
environment: local
fingerprint: sha256:59d53ec7903314ff27e866cdf296fe0af881cfb4623cb0b98f71deaf4379bd81
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T23:35:42Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testQueuePromptDecodesNodeErrorsFromHTTP400 for TC-image-comfyui-http400-node-errors: passed (exit 0).**

Recorded as passed in local at revision 7b49796a078b, observed 2026-11-22T23:35:42Z. The raw log stays in the machine-local store.
