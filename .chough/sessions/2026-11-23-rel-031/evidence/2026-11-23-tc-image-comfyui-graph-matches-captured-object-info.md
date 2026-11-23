---
kind: evidence
id: 2026-11-23-tc-image-comfyui-graph-matches-captured-object-info
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testTextToImageGraphMatchesCapturedObjectInfoFixtures for TC-image-comfyui-graph-matches-captured-object-info: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-graph-matches-captured-object-info]
case_digest: [c329857c838ed3335301194b16971e0c8bc95bbe338fb8d8002e278e69079393]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testTextToImageGraphMatchesCapturedObjectInfoFixtures
exit_code: 0
duration_seconds: 28
revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
content: 8b51b93b99fd5a77bf2fb4fd8ef603c870f97f831ebf603dd385b92be349be5e
environment: local
fingerprint: sha256:f99d8d788e864580f64f4ff04f904760365d37a53613a4422f14b88cab6f4adc
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T00:36:11Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testTextToImageGraphMatchesCapturedObjectInfoFixtures for TC-image-comfyui-graph-matches-captured-object-info: passed (exit 0).**

Recorded as passed in local at revision 15e5035910b6, observed 2026-11-23T00:36:11Z. The raw log stays in the machine-local store.
