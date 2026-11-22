---
kind: evidence
id: 2026-11-22-tc-image-comfyui-filename-aeb5f4
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testComfyUIOutputFilenameUsesUTCTimestampAndSlug for TC-image-comfyui-filename: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-filename]
case_digest: [749b4871c31b2315c7e89bb862b7b68e5a54beb677c63bef318088be1626ddfe]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testComfyUIOutputFilenameUsesUTCTimestampAndSlug
exit_code: 0
duration_seconds: 12
revision: 01753dc955516524d7a7a697b3caa93c96cd3299
content: 792f038dc8f57b0f7f59883eb112df81008778126d73b05394f406719610a4dc
environment: local
fingerprint: sha256:9804dc2d80f76df179f27e5423bd85cf934ed7d68c490729f98c847baeeffb6f
criteria: [TOB-2, TOB-6]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T20:28:48Z
actor:
  - terminal: t143
---
**Ran swift test --filter ComfyUITests --filter testComfyUIOutputFilenameUsesUTCTimestampAndSlug for TC-image-comfyui-filename: passed (exit 0).**

Recorded as passed in local at revision 01753dc95551, observed 2026-11-22T20:28:48Z. The raw log stays in the machine-local store.
