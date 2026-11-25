---
id: 2026-11-25-vault-index-fallback-drop-md-not-a-character
title: "vault index fallback: drop .md, not a character"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-25
time: 2026-11-25T21:04:48Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q-4-2.md
  - .specsync/archive/changes/2026-11-25-vault-index-title-fallback-drops-the-md-extension-not-one-character/
record: .chough/archive/sessions/2026-11-25-q-4-2.md
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
# vault index fallback: drop .md, not a character

The index title fallback trimmed one character instead of the .md extension, so an untitled 'My Note.md' indexed as 'My Note.m'. Vault.title(ofFile:) now drops exactly the .md suffix, keeping the empty-name guard. Verified: new test red before ('My Note.m') and green after, front-matter title still wins, end-to-end indexEntries check, suite 144/144, and a real-path run of the built CLI writing '- [My Note](inbox/My Note.md)'. TC-vault-index runs not-run through the cargo-test adapter (bug filed in q-4-1), bound test run directly and passing. Next: q-4-3 (the YAML-quotes title fix, declared dependent on this one).

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q-4-2.md) · [the archived change](../../.specsync/archive/changes/2026-11-25-vault-index-title-fallback-drops-the-md-extension-not-one-character/)
