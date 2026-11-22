---
kind: evidence
id: 2026-11-22-tc-image-comfyui-status-json-stable
aliases: []
claim: "Ran cargo test --locked --test TobKitTests -- --exact testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: not-run (exit 101, tests run 0)."
result: not-run
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-status-json-stable]
case_digest: [13bdbae0af663feb5b1095e7aa55f4d609db797ac3bfba5b97f1a4d8bb006b62]
command:
  - cargo
  - test
  - "--locked"
  - "--test"
  - TobKitTests
  - "--"
  - "--exact"
  - testComfyUIStatusReportEncodesStableSortedCompactJSON
exit_code: 101
tests_run: 0
duration_seconds: 0
revision: 01753dc955516524d7a7a697b3caa93c96cd3299
content: 792f038dc8f57b0f7f59883eb112df81008778126d73b05394f406719610a4dc
environment: local
fingerprint: sha256:18f3595bcb8853d85d5e31e106c077fd298eff18aaaf6bb3895026355a7b2052
criteria: [TOB-1, TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior"
  - inherited environment variables were not recorded
observed: 2026-11-22T20:27:15Z
actor:
  - terminal: t143
---
**Ran cargo test --locked --test TobKitTests -- --exact testComfyUIStatusReportEncodesStableSortedCompactJSON for TC-image-comfyui-status-json-stable: not-run (exit 101, tests run 0).**

Recorded as not-run in local at revision 01753dc95551, observed 2026-11-22T20:27:15Z. The raw log stays in the machine-local store.
