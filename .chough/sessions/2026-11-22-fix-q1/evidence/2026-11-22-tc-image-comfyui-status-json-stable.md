---
kind: evidence
id: 2026-11-22-tc-image-comfyui-status-json-stable
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-status-json-stable]
case_digest: [af29f1a028575a5beba83f225db0f95615c7376a4ab40ba7eb0a33e482ad2663]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testComfyUIStatusReportEncodesStableSortedCompactJSON
exit_code: 0
duration_seconds: 28
revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
content: 23290e6dabfabecca1a59128cf52d1c1d49522c7612e2880d5c1e6df57bfe647
environment: local
fingerprint: sha256:00ce87d0fa94791f7b5081a330a29d04fd8be390a77ca878e9cb1ef05611a761
criteria: [TOB-1, TOB-2, TOB-6]
requirements: [REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T23:33:18Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: passed (exit 0).**

Recorded as passed in local at revision 7b49796a078b, observed 2026-11-22T23:33:18Z. The raw log stays in the machine-local store.
