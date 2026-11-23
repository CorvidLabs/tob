---
kind: evidence
id: 2026-11-23-tc-image-comfyui-status-live-shape
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testComfyUISystemStatsDecodesComfyuiVersionKey --filter testImageStatusServerUsageErrorAndProbeTimeout for TC-image-comfyui-status-live-shape: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-status-live-shape]
case_digest: [7bb2e9cdb975056241109d236fe4ae2333c3bce14f4c18b86f2f941ed403f07a]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testComfyUISystemStatsDecodesComfyuiVersionKey
  - "--filter"
  - testImageStatusServerUsageErrorAndProbeTimeout
exit_code: 0
duration_seconds: 28
revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
content: 8b51b93b99fd5a77bf2fb4fd8ef603c870f97f831ebf603dd385b92be349be5e
environment: local
fingerprint: sha256:68a1eac9b8e927332d06f6e62019d0255468e0d62d0b875f9556adfb1743d43a
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-8]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T00:37:38Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testComfyUISystemStatsDecodesComfyuiVersionKey --filter testImageStatusServerUsageErrorAndProbeTimeout for TC-image-comfyui-status-live-shape: passed (exit 0).**

Recorded as passed in local at revision 15e5035910b6, observed 2026-11-23T00:37:38Z. The raw log stays in the machine-local store.
