---
id: 2026-12-13-q-19-tob-cli-self-update-in-binary-experience
title: "q-19: tob CLI self-update + in-binary experience"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-13
time: 2026-12-13T19:08:08Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-13-tob19-cli-selfupdate.md
  - .specsync/archive/changes/2026-12-13-tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint/
record: .chough/archive/sessions/2026-12-13-tob19-cli-selfupdate.md
actor:
  - terminal: t1t7
---
# q-19: tob CLI self-update + in-binary experience

q-19: tob CLI self-update + in-binary experience (TOB-19): tob update downloads the release asset, verifies SHA-256, installs into the user's local bin directory with explicit network only and a plain offline failure; passive daily release check with a non-blocking hint; guide/onboard teach the chough-first session rule

Why: 0xLeif decided "q-19 scope approval: REQ-core-cli-update-1 (self-update SHA-256, explicit network, daily-stamp hint, in-binary chough-first guide/onboard; affected_paths core; new files SelfUpdate.swift + Update.swift + SelfUpdateTests.swift)": "both" (pi chat session 01a26abf-ffc9-7183-8cd3-baf23b3f5b45,…

Verified: REQ-core-cli-update-1 (q-19 review round 2) real-path smoke at 71e8d96: TOB_UPDATE_API_BASE=https://evil.example tob --version -> 'tob: update hint disabled — configuration refused: ...

Read more: [the story](../../.chough/archive/sessions/2026-12-13-tob19-cli-selfupdate.md) · [the archived change](../../.specsync/archive/changes/2026-12-13-tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint/)
