---
kind: evidence
id: 2026-11-22-tc-image-comfyui-down-paths-8d134b
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-down-paths]
case_digest: [2b7c077e9bde95b83694048bdbbbc2059355472e747f9c30d2485aadb752a2fd]
command: [swift, test, --filter, ComfyUITests, --filter, testComfyUIStatusReportDownCarriesNulls]
exit_code: 0
duration_seconds: 12
revision: 01753dc955516524d7a7a697b3caa93c96cd3299
content: 792f038dc8f57b0f7f59883eb112df81008778126d73b05394f406719610a4dc
environment: local
fingerprint: sha256:4f4a198ac0a55ff2b3abdf1878c04b0df85c0418f6db25f614f609fbb1ec159c
criteria: [TOB-1, TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7, REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T20:28:35Z
actor:
  - terminal: t143
---
**Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: passed (exit 0).**

Recorded as passed in local at revision 01753dc95551, observed 2026-11-22T20:28:35Z. The raw log stays in the machine-local store.
