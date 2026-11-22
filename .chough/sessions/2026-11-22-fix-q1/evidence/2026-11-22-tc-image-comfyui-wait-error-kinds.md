---
kind: evidence
id: 2026-11-22-tc-image-comfyui-wait-error-kinds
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
duration_seconds: 29
revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
content: 23290e6dabfabecca1a59128cf52d1c1d49522c7612e2880d5c1e6df57bfe647
environment: local
fingerprint: sha256:a30ab451bcf081c103672a5bd39ced4912e6a14db319df511de7a16713f92fc1
criteria: [TOB-2, TOB-6, TOB-9]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T23:36:12Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testWaitForPromptDistinguishesTimeoutUnreachableAndHTTPErrors for TC-image-comfyui-wait-error-kinds: passed (exit 0).**

Recorded as passed in local at revision 7b49796a078b, observed 2026-11-22T23:36:12Z. The raw log stays in the machine-local store.
