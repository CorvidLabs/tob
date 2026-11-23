---
kind: evidence
id: 2026-11-23-tc-image-comfyui-wait-loop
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
revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
content: 8b51b93b99fd5a77bf2fb4fd8ef603c870f97f831ebf603dd385b92be349be5e
environment: local
fingerprint: sha256:50fdda8eeb5348c64225d3bb20a9e975b4c468964a0763e7f8c5552fb05d9040
criteria: [TOB-2, TOB-6]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T00:34:44Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testWaitForPromptPollsUntilTheJobSucceeds for TC-image-comfyui-wait-loop: passed (exit 0).**

Recorded as passed in local at revision 15e5035910b6, observed 2026-11-23T00:34:44Z. The raw log stays in the machine-local store.
