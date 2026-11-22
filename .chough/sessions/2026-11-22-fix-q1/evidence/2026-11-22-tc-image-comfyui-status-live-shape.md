---
kind: evidence
id: 2026-11-22-tc-image-comfyui-status-live-shape
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testComfyUISystemStatsDecodesComfyuiVersionKey --filter testImageStatusServerUsageErrorAndProbeTimeout for TC-image-comfyui-status-live-shape: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-status-live-shape]
case_digest: [7bb2e9cdb975056241109d236fe4ae2333c3bce14f4c18b86f2f941ed403f07a]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testComfyUISystemStatsDecodesComfyuiVersionKey
  - "--filter"
  - testImageStatusServerUsageErrorAndProbeTimeout
exit_code: 0
duration_seconds: 28
revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
content: 23290e6dabfabecca1a59128cf52d1c1d49522c7612e2880d5c1e6df57bfe647
environment: local
fingerprint: sha256:3a48ceee67a436fff0b1d7a8fcf7880f7e1a7ee92e5e218f8a3ef7dd007f9e38
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T23:36:41Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testComfyUISystemStatsDecodesComfyuiVersionKey --filter testImageStatusServerUsageErrorAndProbeTimeout for TC-image-comfyui-status-live-shape: passed (exit 0).**

Recorded as passed in local at revision 7b49796a078b, observed 2026-11-22T23:36:41Z. The raw log stays in the machine-local store.
