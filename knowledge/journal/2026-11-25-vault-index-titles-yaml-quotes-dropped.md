---
id: 2026-11-25-vault-index-titles-yaml-quotes-dropped
title: "vault index titles: YAML quotes dropped"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-25
time: 2026-11-25T21:14:32Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-25-q-4-3.md
  - .specsync/archive/changes/2026-11-25-index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x/
record: .chough/archive/sessions/2026-11-25-q-4-3.md
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
# vault index titles: YAML quotes dropped

A front-matter title in surrounding YAML quotes (title: "X" or title: 'X') indexed with the quotes. frontMatterTitle now strips one matching pair, leaving unquoted and unbalanced values untouched, and an empty quoted value falls back to the file-name rule. Verified: new test red before (quotes kept) and green after, end-to-end indexEntries check, suite 145/145, and a real-path run of the built CLI writing '- [Quoted Real](inbox/quoted.md)'. The delta was rebased onto the canonical REQ-vault-12 as materialized by the declared dependency q-4-2 (no requirement text changed by the rebase) and re-approved through the same relay. All three q-4 definitions are now shipped to done.

Read more: [the story](../../.chough/archive/sessions/2026-11-25-q-4-3.md) · [the archived change](../../.specsync/archive/changes/2026-11-25-index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x/)
