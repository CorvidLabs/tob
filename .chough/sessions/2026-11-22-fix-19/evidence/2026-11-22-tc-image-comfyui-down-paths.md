---
kind: evidence
id: 2026-11-22-tc-image-comfyui-down-paths
aliases: []
claim: "Ran cargo test --locked --test TobKitTests -- --exact testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: not-run (exit 101, tests run 0)."
result: not-run
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-down-paths]
case_digest: [0e2486fa93727d7d7b945cac4204efbb7bc972381a033b559531019e4ce3145b]
command:
  - cargo
  - test
  - "--locked"
  - "--test"
  - TobKitTests
  - "--"
  - "--exact"
  - testComfyUIStatusReportDownCarriesNulls
exit_code: 101
tests_run: 0
duration_seconds: 0
revision: 01753dc955516524d7a7a697b3caa93c96cd3299
content: 792f038dc8f57b0f7f59883eb112df81008778126d73b05394f406719610a4dc
environment: local
fingerprint: sha256:18f3595bcb8853d85d5e31e106c077fd298eff18aaaf6bb3895026355a7b2052
criteria: [TOB-6, TOB-9]
requirements: [REQ-image-7, REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - "cargo exited 101 before reporting any test result: a build or environment failure, not an assertion about the behavior"
  - inherited environment variables were not recorded
observed: 2026-11-22T20:27:15Z
actor:
  - terminal: t143
---
**Ran cargo test --locked --test TobKitTests -- --exact testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: not-run (exit 101, tests run 0).**

Recorded as not-run in local at revision 01753dc95551, observed 2026-11-22T20:27:15Z. The raw log stays in the machine-local store.
