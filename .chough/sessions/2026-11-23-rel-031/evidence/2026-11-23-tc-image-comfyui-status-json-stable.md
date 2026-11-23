---
kind: evidence
id: 2026-11-23-tc-image-comfyui-status-json-stable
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
revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
content: 8b51b93b99fd5a77bf2fb4fd8ef603c870f97f831ebf603dd385b92be349be5e
environment: local
fingerprint: sha256:0cc609eb737dfd06bcc9142758fd4009231c82d8a05ce112652db8d0c1453d57
criteria: [TOB-1, TOB-2, TOB-6]
requirements: [REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T00:34:15Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: passed (exit 0).**

Recorded as passed in local at revision 15e5035910b6, observed 2026-11-23T00:34:15Z. The raw log stays in the machine-local store.
