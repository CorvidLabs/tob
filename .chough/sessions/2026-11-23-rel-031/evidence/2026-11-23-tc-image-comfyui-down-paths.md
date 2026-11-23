---
kind: evidence
id: 2026-11-23-tc-image-comfyui-down-paths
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
revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
content: 8b51b93b99fd5a77bf2fb4fd8ef603c870f97f831ebf603dd385b92be349be5e
environment: local
fingerprint: sha256:ca652b90a7471abccaa17b87b6e4e0f0a021c6600ccd2528e12b389155605e54
criteria: [TOB-1, TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7, REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T00:35:13Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testComfyUIStatusReportDownCarriesNulls for TC-image-comfyui-down-paths: passed (exit 0).**

Recorded as passed in local at revision 15e5035910b6, observed 2026-11-23T00:35:13Z. The raw log stays in the machine-local store.
