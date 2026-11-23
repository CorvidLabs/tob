---
kind: evidence
id: 2026-11-23-tc-image-comfyui-filename
aliases: []
claim: "Ran swift test --filter ComfyUITests --filter testComfyImageFilenameIsTimestampSlugAndComfyuiSuffix for TC-image-comfyui-filename: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-image-comfyui-filename]
case_digest: [9110f31de3a4f826618717117280f3ffbcee0313cc4fd052a24d3733b788e098]
command:
  - swift
  - test
  - "--filter"
  - ComfyUITests
  - "--filter"
  - testComfyImageFilenameIsTimestampSlugAndComfyuiSuffix
exit_code: 0
duration_seconds: 28
revision: 15e5035910b6e3fd2b639e78e5626433b8f85ce7
content: 8b51b93b99fd5a77bf2fb4fd8ef603c870f97f831ebf603dd385b92be349be5e
environment: local
fingerprint: sha256:2cb13fe96d67c7831eaf5d49f2293798ef14a439925aaf2b72eece776829c4b4
criteria: [TOB-2, TOB-6]
requirements: [REQ-image-7]
contracts: [specs/image/image.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-11-23T00:35:42Z
actor:
  - terminal: t14g
---
**Ran swift test --filter ComfyUITests --filter testComfyImageFilenameIsTimestampSlugAndComfyuiSuffix for TC-image-comfyui-filename: passed (exit 0).**

Recorded as passed in local at revision 15e5035910b6, observed 2026-11-23T00:35:42Z. The raw log stays in the machine-local store.
