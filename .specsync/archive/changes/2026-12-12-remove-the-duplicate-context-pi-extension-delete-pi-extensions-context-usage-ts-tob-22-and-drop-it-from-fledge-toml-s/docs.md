---
change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
artifact: docs
---

# Docs

- CHANGELOG.md gains a new "Unreleased"-style entry at ship time recording the
  removal (the install task now copies two extensions; `/context` comes from
  `pi-context-view`). Historical entries are not edited.
- No README or guide sections describe `context-usage.ts` beyond CHANGELOG
  history and the `pi` spec (both handled by the delta/build work).
