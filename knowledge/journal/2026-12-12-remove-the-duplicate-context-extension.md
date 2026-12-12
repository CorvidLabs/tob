---
id: 2026-12-12-remove-the-duplicate-context-extension
title: Remove the duplicate /context extension
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-12
time: 2026-12-12T17:17:11Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-12-remove-context-usage-extension.md
  - .specsync/archive/changes/2026-12-12-remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s/
record: .chough/archive/sessions/2026-12-12-remove-context-usage-extension.md
actor:
  - terminal: t1vd
---
# Remove the duplicate /context extension

Remove the duplicate /context extension: delete pi-extensions/context-usage.ts and stop copying it in fledge.toml's install task, so pi-context-view is the single /context provider (Leif, pi chat 2026-12-12)

Verified: The duplicate /context extension is gone and nothing regressed: pi-extensions/ holds only omlx-status.ts, tob.test.ts, tob.ts (context-usage.ts deleted); fledge.toml's install task and specs/pi name no context-usage.ts or REQ-pi-7; specsync check --spec pi passed; fledge run test-pi green (fail 0, 2.1s); the installed duplicate in the user Pi extensions directory was removed earlier the same day, leaving pi-context-view as the single /context provider.

Read more: [the story](../../.chough/archive/sessions/2026-12-12-remove-context-usage-extension.md) · [the archived change](../../.specsync/archive/changes/2026-12-12-remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s/)
