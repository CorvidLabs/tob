---
change: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model
artifact: docs
---

# Docs

- **`docs/OMLX.md`** — a new section, *"`tob omlx usage` — the daily usage
  snapshot"*, after the `tob omlx status` section: what it writes and where, the nine
  row keys, the idempotency rule and its merge key, `$TOB_USAGE`, the local-day vs
  server-window caveat, the key caveat (the usage endpoint is admin-scoped, so the
  agents' sub key gets 401 there — measured 2026-11-21 in the same document), and the
  unreachable-server behaviour. The document's opening line now names the new command
  beside `tob omlx status`.
- **`README.md`** — the command table gains the `tob omlx usage` row beside
  `tob omlx status`. The XP section needed no change: `omlx` is outside the fixed
  paying map, so the command pays nothing (REQ-core-41).
- **`changelog.d/2026-12-11-omlx-usage-history.md`** — the release note for the new
  subcommand.
- **No help-text file to regenerate.** The help surface renders from the registered
  ArgumentParser tree (REQ-core-44); adding the subcommand to
  `Omlx.configuration.subcommands` is what makes `tob omlx --help` list it.
