---
id: 2026-11-25-vault-read-refuses-symlinks-out-of-agents
title: vault read refuses symlinks out of agents/
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-25
time: 2026-11-25T20:57:16Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q-4-1.md
  - .specsync/archive/changes/2026-11-25-readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the/
record: .chough/archive/sessions/2026-11-25-q-4-1.md
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
# vault read refuses symlinks out of agents/

readVaultNote now returns contents, missing or refused: the note's resolved path must stay inside the resolved agents/ folder, so symlinks (and symlinked parents) pointing at people/ or outside the vault are refused, and the refusal says refused - agent notes only, never create-the-note. Verified: suite 143/143, red proof that the pre-fix logic leaked a people/ note through the escaping symlink, and a real-path run of the built CLI; bound vault cases run not-run through the cargo-test adapter (bug filed), bound tests run directly and passing. Next: merge with the rest of the q-4 batch; when the character panel lands REQ-core-26/27, order the core requirements file 23,24,25,26,27,28.

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q-4-1.md) · [the archived change](../../.specsync/archive/changes/2026-11-25-readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the/)
