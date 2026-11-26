---
id: 2026-11-26-image-3d-restyle-finds-its-own-binary-via
title: image 3d --restyle finds its own binary via…
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-26
time: 2026-11-26T03:03:57Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q6-1.md
  - .specsync/archive/changes/2026-11-26-image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle/
record: .chough/archive/sessions/2026-11-25-q6-1.md
actor:
  - terminal: t14z
---
# image 3d --restyle finds its own binary via…

image 3d --restyle finds its own binary via Bundle.main.executableURL and probes ComfyUI before the restyle

Why: leif decided "Scope approval of image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z; native approval recorded by pi-t14z via chough change approve); recorded by pi-t195 worker (Qwen3.8-27B-oQ6e-mtp); a relayed claim, not authenticated; no native approval ran (--no-native)

Verified: Ran swift test --filter testTobExecutablePathIsTheBundleExecutable for TC-core-image3d-executable-bundle: passed (exit 0). - 590fd029a674; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q6-1.md) · [the archived change](../../.specsync/archive/changes/2026-11-26-image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle/)
