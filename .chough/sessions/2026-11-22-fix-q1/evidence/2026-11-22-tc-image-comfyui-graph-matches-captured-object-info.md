---
kind: evidence
id: 2026-11-22-tc-image-comfyui-graph-matches-captured-object-info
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
duration_seconds: 29
revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
content: 23290e6dabfabecca1a59128cf52d1c1d49522c7612e2880d5c1e6df57bfe647
environment: local
fingerprint: sha256:e64cec06a509fbfc27b5c752d917d184e7d9a2c5efc127cb3da3a3ba3c4ccbe0
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T23:35:13Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testTextToImageGraphMatchesCapturedObjectInfoFixtures for TC-image-comfyui-graph-matches-captured-object-info: passed (exit 0).**

Recorded as passed in local at revision 7b49796a078b, observed 2026-11-22T23:35:13Z. The raw log stays in the machine-local store.
