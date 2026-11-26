---
id: 2026-11-26-vault-boundary-fixes
title: vault boundary fixes
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-26
time: 2026-11-26T06:05:41Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-26-2026-11-25-vault-boundary-fixes.md
  - .specsync/archive/changes/2026-11-26-vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it/
record: .chough/archive/sessions/2026-11-26-2026-11-25-vault-boundary-fixes.md
actor:
  - terminal: t14z
---
# vault boundary fixes

vault boundary fixes (Fable round-4 items 4, 5, 6, 8): index skips symlinked/non-regular notes, readVaultNote TOCTOU re-check, policy-boundary docs, trailing newline

Why: already decided natively: the orchestrator (t14z) recorded the scope approval with chough change approve --actor leif (words 'Dispatch fix round (Recommended)', the selected option label of the structured verdict interview, pi chat t14z 2026-11-26T03:01Z, ask_user_question round 4), --recorded-by pi-t14z; committed as 097ec0c; native state approved, both deltas intact

Verified: Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0).

Read more: [the story](../../.chough/archive/sessions/2026-11-26-2026-11-25-vault-boundary-fixes.md) · [the archived change](../../.specsync/archive/changes/2026-11-26-vault-index-skips-symlinked-and-non-regular-notes-readvaultnote-re-resolves-the-note-path-right-before-opening-it/)
