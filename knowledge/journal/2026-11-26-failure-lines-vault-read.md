---
id: 2026-11-26-failure-lines-vault-read
title: Failure lines (vault read
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-26
time: 2026-11-26T03:03:30Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q6-5.md
  - .specsync/archive/changes/2026-11-26-failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean/
record: .chough/archive/sessions/2026-11-25-q6-5.md
actor:
  - terminal: t14z
---
# Failure lines (vault read

Failure lines (vault read, image 3d ComfyUI-isnt-running) go to stderr, keeping stdout clean

Why: leif decided "Scope approval of failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z; native approval recorded by pi-t14z via chough change approve); recorded by pi-t195 worker (Qwen3.8-27B-oQ6e-mtp); a relayed claim, not authenticated; no native approval ran (--no-native)

Verified: Ran swift test --filter testVaultReadSuccessPrintsNoteBodyOnStdout for TC-core-vault-read-success-stdout: passed (exit 0). - 8bf8c2e334e8; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q6-5.md) · [the archived change](../../.specsync/archive/changes/2026-11-26-failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean/)
