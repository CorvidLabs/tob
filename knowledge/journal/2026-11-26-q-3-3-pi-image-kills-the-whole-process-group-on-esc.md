---
id: 2026-11-26-q-3-3-pi-image-kills-the-whole-process-group-on-esc
title: "q-3-3: Pi /image kills the whole process group on Esc"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-26
time: 2026-11-26T14:19:04Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q3-3.md
  - .specsync/archive/changes/2026-11-26-pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops/
record: .chough/archive/sessions/2026-11-25-q3-3.md
actor:
  - terminal: t14z
---
# q-3-3: Pi /image kills the whole process group on Esc

q-3-3: Pi /image kills the whole process group on Esc, with an extension test

Why: 0xLeif decided "Scope approval of pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z (Leif answered 'Approve now, renumber at merge (Recommended)' covering all 11 dogfood definitions); relayed by pi-t14z, who recorded it natively via chough change approve (commit 9b42a1b, approvals.json gate definition)); recorded by pi-t193 (flint worker, omlx/flint-oQ4e) — relay of the recorded decision; a relayed claim, not…

Verified: REQ-pi-8: streamCommand (the function the /image handler really calls) now spawns detached on POSIX so the child leads its own process group; killGroup signals the whole group (process.kill(-child.pid,…

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q3-3.md) · [the archived change](../../.specsync/archive/changes/2026-11-26-pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops/)
