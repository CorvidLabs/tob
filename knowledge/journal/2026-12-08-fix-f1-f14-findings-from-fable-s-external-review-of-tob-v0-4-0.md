---
id: 2026-12-08-fix-f1-f14-findings-from-fable-s-external-review-of-tob-v0-4-0
title: Fix F1-F14 findings from Fable's external review of tob v0.4.0
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-08
time: 2026-12-08T00:42:47Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-29-v040-f1-f14.md
  - .specsync/archive/changes/2026-12-08-fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per/
record: .chough/archive/sessions/2026-11-29-v040-f1-f14.md
actor:
  - terminal: t14z
---
# Fix F1-F14 findings from Fable's external review of tob v0.4.0

Fix F1-F14 findings from Fable's external review of tob v0.4.0 (main @ f06f282, verdict BLOCK): reproduce each on macOS with the real build, fix F1-F6 with real-argv tests failing before/pass after, F7-F14 fix or needs-decision with options written, one finding per commit with the finding number, full swift test green with the real count, CHANGELOG [Unreleased] + README updated to match behaviour; no SpecSync change or…

Why: 0xLeif decided "Approve the scope of fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per": "yes, approve the scope" (pi chat (this…

Verified: Full swift test green after every finding commit: F4 391, F11 398, F12 415, F14 418, review fixes 419, 0 failures each.

Read more: [the story](../../.chough/archive/sessions/2026-11-29-v040-f1-f14.md) · [the archived change](../../.specsync/archive/changes/2026-12-08-fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per/)
