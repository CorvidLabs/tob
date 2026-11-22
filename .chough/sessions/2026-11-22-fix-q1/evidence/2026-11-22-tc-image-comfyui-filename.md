---
kind: evidence
id: 2026-11-22-tc-image-comfyui-filename
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testComfyImageFilenameIsTimestampSlugAndComfyuiSuffix for TC-image-comfyui-filename: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-filename]
case_digest: [9110f31de3a4f826618717117280f3ffbcee0313cc4fd052a24d3733b788e098]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testComfyImageFilenameIsTimestampSlugAndComfyuiSuffix
exit_code: 0
duration_seconds: 28
revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
content: 23290e6dabfabecca1a59128cf52d1c1d49522c7612e2880d5c1e6df57bfe647
environment: local
fingerprint: sha256:a78e4cbd29354cedc2c48f14e0e64a85899c1a19144069a10c0401c226ff0b9f
criteria: [TOB-2, TOB-6]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T23:34:44Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testComfyImageFilenameIsTimestampSlugAndComfyuiSuffix for TC-image-comfyui-filename: passed (exit 0).**

Recorded as passed in local at revision 7b49796a078b, observed 2026-11-22T23:34:44Z. The raw log stays in the machine-local store.
