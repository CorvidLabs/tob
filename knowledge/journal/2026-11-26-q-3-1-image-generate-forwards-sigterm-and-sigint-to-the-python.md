---
id: 2026-11-26-q-3-1-image-generate-forwards-sigterm-and-sigint-to-the-python
title: "q-3-1: image generate forwards SIGTERM and SIGINT to the Python…"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-26
time: 2026-11-26T14:18:47Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q3-1.md
  - .specsync/archive/changes/2026-11-26-image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops/
record: .chough/archive/sessions/2026-11-25-q3-1.md
actor:
  - terminal: t14z
---
# q-3-1: image generate forwards SIGTERM and SIGINT to the Python…

q-3-1: image generate forwards SIGTERM and SIGINT to the Python child so a cancelled generation stops

Why: 0xLeif decided "Scope approval of image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z (Leif answered 'Approve now, renumber at merge (Recommended)' covering all 11 dogfood definitions); relayed by pi-t14z, who recorded it natively via chough change approve (commit 9b42a1b, approvals.json gate…

Verified: REQ-core-26 at the final revision (supersedes the 146-test observation at 2347c5e): after the reviewer fixes (handler records the signum only when a child exists…

Next: qwen38-checker (hc t19b) left one decision to Leif: the gate-closed relay entry was written as actor 0xLeif by pi-t193 at 19:50:45Z (a relayed claim, self-labelled,…

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q3-1.md) · [the archived change](../../.specsync/archive/changes/2026-11-26-image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops/)
