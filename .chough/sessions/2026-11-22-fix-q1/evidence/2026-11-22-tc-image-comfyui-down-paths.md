---
kind: evidence
id: 2026-11-22-tc-image-comfyui-down-paths
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-down-paths]
case_digest: [6053a20b8a1e18e0aa64c06fc714e78c4118da18e13455ca1f9734b939bdaf3b]
command: [swift, test, --filter, ComfyUITests, --filter, testComfyUIStatusReportDownCarriesNulls]
exit_code: 0
duration_seconds: 28
revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
content: 23290e6dabfabecca1a59128cf52d1c1d49522c7612e2880d5c1e6df57bfe647
environment: local
fingerprint: sha256:270208f2ea9c078572f5ed42613b2ced981bcb44c1ea22b05a57a989472b760f
criteria: [TOB-1, TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7, REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T23:34:15Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: passed (exit 0).**

Recorded as passed in local at revision 7b49796a078b, observed 2026-11-22T23:34:15Z. The raw log stays in the machine-local store.
