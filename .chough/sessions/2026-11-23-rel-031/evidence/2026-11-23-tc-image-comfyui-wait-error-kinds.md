---
kind: evidence
id: 2026-11-23-tc-image-comfyui-wait-error-kinds
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testWaitForPromptDistinguishesTimeoutUnreachableAndHTTPErrors for TC-image-comfyui-wait-error-kinds: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-wait-error-kinds]
case_digest: [8f6cf02ef6e7360ba9bbcb47c4c37752381fe833dba9e9646c164c3eaea798c8]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testWaitForPromptDistinguishesTimeoutUnreachableAndHTTPErrors
exit_code: 0
duration_seconds: 28
revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
content: 8b51b93b99fd5a77bf2fb4fd8ef603c870f97f831ebf603dd385b92be349be5e
environment: local
fingerprint: sha256:94316354b231f53585d40729cda8fef1d046e71e70508da0a6502d06063d5170
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T00:37:09Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testWaitForPromptDistinguishesTimeoutUnreachableAndHTTPErrors for TC-image-comfyui-wait-error-kinds: passed (exit 0).**

Recorded as passed in local at revision 15e5035910b6, observed 2026-11-23T00:37:09Z. The raw log stays in the machine-local store.
