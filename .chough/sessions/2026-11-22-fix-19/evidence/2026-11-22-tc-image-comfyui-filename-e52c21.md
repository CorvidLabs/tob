---
kind: evidence
id: 2026-11-22-tc-image-comfyui-filename-e52c21
aliases: []
claim: "Ran cargo test --locked --test TobKitTests -- --exact testComfyUIOutputFilenameUsesUTCTimestampAndSlug for TC-image-comfyui-filename: not-run (exit 101, tests run 0)."
result: not-run
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-filename]
case_digest: [745d07bab978cd0e85b8ebd63dcf61af13cbc69969791a9934c20d3c0c9e61c7]
command:
  - cargo
  - test
  - "--locked"
  - "--test"
  - TobKitTests
  - "--"
  - "--exact"
  - testComfyUIOutputFilenameUsesUTCTimestampAndSlug
exit_code: 101
tests_run: 0
duration_seconds: 0
revision: 01753dc955516524d7a7a697b3caa93c96cd3299
content: 792f038dc8f57b0f7f59883eb112df81008778126d73b05394f406719610a4dc
environment: local
fingerprint: sha256:18f3595bcb8853d85d5e31e106c077fd298eff18aaaf6bb3895026355a7b2052
criteria: [TOB-2, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior"
  - inherited environment variables were not recorded
observed: 2026-11-22T20:27:17Z
actor:
  - terminal: t143
---
**Ran cargo test --locked --test TobKitTests -- --exact testComfyUIOutputFilenameUsesUTCTimestampAndSlug for TC-image-comfyui-filename: not-run (exit 101, tests run 0).**

Recorded as not-run in local at revision 01753dc95551, observed 2026-11-22T20:27:17Z. The raw log stays in the machine-local store.
