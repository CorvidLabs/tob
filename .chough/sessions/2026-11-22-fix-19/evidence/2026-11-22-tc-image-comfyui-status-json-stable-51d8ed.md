---
kind: evidence
id: 2026-11-22-tc-image-comfyui-status-json-stable-51d8ed
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-status-json-stable]
case_digest: [30d9f0ab2191602662d4817f234826143b8c6d63f70ccf0ab21a49127c5decdb]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testComfyUIStatusReportEncodesStableSortedCompactJSON
exit_code: 0
duration_seconds: 12
revision: 01753dc955516524d7a7a697b3caa93c96cd3299
content: 792f038dc8f57b0f7f59883eb112df81008778126d73b05394f406719610a4dc
environment: local
fingerprint: sha256:15b6585e9ae161085e992a83e82976e73c0d4267ba3ac90a7e7781c4af0e17a1
criteria: [TOB-1, TOB-2, TOB-6]
requirements: [REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T20:28:10Z
actor:
  - terminal: t143
---
**Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: passed (exit 0).**

Recorded as passed in local at revision 01753dc95551, observed 2026-11-22T20:28:10Z. The raw log stays in the machine-local store.
