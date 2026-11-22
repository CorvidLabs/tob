---
kind: evidence
id: 2026-11-22-tc-image-comfyui-wait-loop
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testWaitForPromptPollsUntilTheJobSucceeds for TC-image-comfyui-wait-loop: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-wait-loop]
case_digest: [5dd1a8e016e22fa0493d9d72b21a0301b205ff781ae559121561f69ef042ade1]
command: [swift, test, --filter, ComfyUITests, --filter, testWaitForPromptPollsUntilTheJobSucceeds]
exit_code: 0
duration_seconds: 28
revision: 7b49796a078b108ee5b7c0bb1d01e1313e3a4e22
content: 23290e6dabfabecca1a59128cf52d1c1d49522c7612e2880d5c1e6df57bfe647
environment: local
fingerprint: sha256:50c4227995f45a6751d42cfe6c786cff488c517c1c550539a04b15f910a82b6f
criteria: [TOB-2, TOB-6]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-22T23:33:46Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testWaitForPromptPollsUntilTheJobSucceeds for TC-image-comfyui-wait-loop: passed (exit 0).**

Recorded as passed in local at revision 7b49796a078b, observed 2026-11-22T23:33:46Z. The raw log stays in the machine-local store.
