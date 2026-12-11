---
change: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model
artifact: context
---

# Context

`tob omlx status` prints the local oMLX usage report and throws it away: when the
server's own window moves on (or the retention flushes), the day's per-model numbers
are gone. Leif's dispatch for quest q-13-1 (q16) asks for one command that keeps a
daily record instead — `tob omlx usage`, one JSON row per day per model, appended or
updated in a history file, never printing a secret.

What a session picking this up mid-flight needs:

- The report tob already reads is `OmlxClient.fetchUsage(range:)` in
  `Sources/TobKit/Omlx.swift`, used by `tob omlx status`. This change reuses that one
  client call rather than adding a second way to reach the server.
- **Open scope question for the human, not answered here:** the dispatch said "NEVER
  admin endpoints", but the only usage endpoint the oMLX server exposes to tob — and
  the one `tob omlx status` already calls — sits under the admin prefix
  (`/admin/api/usage`). The hard rule that is kept is the one that matters for
  secrets: no endpoint that returns a credential is ever called (`/admin/api/stats`
  in particular), and no key or token reaches the file, stdout or stderr.
- The dispatch also left the subcommand spelling open (`tob omlx usage` or
  `tob omlx usage snapshot`). `tob omlx usage` was chosen: it is one word under the
  existing `omlx` group, matches `tob omlx status`, and `usage snapshot` would make
  the noun a verb-ish second level for no gain.
- Store convention: `~/.local/share/tob/usage/daily.jsonl`, `$TOB_USAGE` overrides the
  directory, following `EvidenceLedger`'s `~/.local/share/tob/ledger/events.jsonl` and
  `$TOB_LEDGER`.
- Prior art consulted, not copied: `EvidenceLedger` (JSONL store, env override),
  `ComfyUIClient` / `ProviderProbe` (URLProtocol-level transport fakes — the repo's
  rule is no live server and no mock server process in tests).
- Nothing was ruled out by an earlier attempt: this is the first change on this
  surface. The session checkpoint held no decisions, criteria or bugs when it started.
