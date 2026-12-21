---
id: 2026-12-14-the-daemon-s-fixed-seat-spawn-names
title: The daemon's fixed seat spawn names
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-14
time: 2026-12-14T02:33:07Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-14-daemon-spawn-name-collision.md
  - .specsync/archive/changes/2026-12-14-the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job/
record: .chough/archive/sessions/2026-12-14-daemon-spawn-name-collision.md
actor:
  - terminal: t1t7
---
# The daemon's fixed seat spawn names

The daemon's fixed seat spawn names (tob-<seat>) collide with still-live prior sessions (name_taken): every later scheduled slot for that seat errors spawn-failed. Fix: the daemon reaps its seat's stale live session before spawning (kill-and-respawn), per-slot fallback naming is not in scope unless the reap proves insufficient. Source: root-cause investigation 2026-12-14, daemon bug filed in chough repo; Leif approved scope in pi chat ('i approve').

Why: leif decided "daemon reap-before-spawn scope approval: kill-and-respawn the seat's still-live session under its tob-owned spawn name before spawning the scheduled job (REQ-daemon-reap-1, DAEMON-9/DAEMON-10); per-slot names and the hc name_taken kind are out of scope": "i approve" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45, 2026-12-14 ~18:40 local — Leif's reply to my report of the daemon spawn-failed root cause…

Read more: [the story](../../.chough/archive/sessions/2026-12-14-daemon-spawn-name-collision.md) · [the archived change](../../.specsync/archive/changes/2026-12-14-the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job/)
