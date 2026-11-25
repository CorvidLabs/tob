---
change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
artifact: research
---

# Research

Current code (read-only investigation):

- `frontMatterTitle(ofContents:)`
  (`Sources/TobKit/Vault.swift`, line ~185): scans for a line starting
  with `title: `, trims the value, and returns it verbatim (nil when
  empty). No quote handling of any kind, so `title: "X"` returns the
  four-character value `"X"` with quotes.
- `Vault.title(ofFile:)` passes the value straight through, and
  `indexEntries`/`indexContent` render it, so the quotes reach
  `agents/index.md`.
- The notes template (`Vault.noteContent`) writes `title:` unquoted, so
  the bug only bites notes whose author (human or agent) quoted the
  title — but that is a normal YAML habit, and Obsidian itself stores
  quoted titles.
- `frontMatterTitle` is the only title path (the fallback is a separate
  expression in `title(ofFile:)` — q-4-2), so one fix point covers the
  whole finding.
