---
change: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model
artifact: plan
---

# Plan

## Approach

One new TobKit type and one new command, both small and beside the code they mirror.

1. `Sources/TobKit/OmlxUsageHistory.swift` — `OmlxUsageRow` (the nine pinned keys,
   mapped from `OmlxUsageModel`, absent fields as 0) and the `OmlxUsageHistory`
   namespace: `fileURL(env:home:)` (`$TOB_USAGE`, else the tob data directory),
   `today()`, `rows(from:date:)`, `merge(existing:with:)` keyed on (date, model),
   `read(at:)` which counts unreadable lines instead of dropping them, `write(_:to:)`
   and `record(usage:date:at:)`.
2. `Sources/TobKit/Omlx.swift` — `OmlxClient` gains an optional injected
   `URLSession` (default unchanged), the same seam `ComfyUIClient` already has, so a
   test can fake the transport without a server.
3. `Sources/tob/Commands/OmlxUsage.swift` — `OmlxUsageSnapshot`, commandName
   `usage`, registered on the `omlx` group. Its `run()` is a thin wrapper over the
   static `record(url:range:json:session:fileURL:)`, which is the whole handler: fetch
   → merge → write → report. Tests drive that entry point with a stubbed session and a
   temp file; the real `run()` path is pinned separately against an unreachable server.
4. Docs: a `tob omlx usage` section in `docs/OMLX.md`, the command-table row in
   `README.md`, and a `changelog.d` entry.

## Out of scope

- Reading the history back (`tob omlx usage --show`, a trend report, pruning old
  days). This change only writes and updates rows.
- Any new endpoint, any scheduling (no daemon job runs the snapshot), and any
  change to `tob omlx status`'s output.
- XP: `omlx` stays outside the fixed paying map, so the command pays nothing.
- The oMLX server itself.

## Steps

1. Write `Tests/TobKitTests/OmlxUsageHistoryTests.swift` first and watch it fail to
   compile — the red for the two pins the dispatch names (row schema, same-day
   idempotency).
2. Add `OmlxUsageRow` + `OmlxUsageHistory`; re-run the filter.
3. Add the `OmlxClient` session seam and the `OmlxUsageSnapshot` command; register it
   on the `omlx` group; re-run the filter.
4. Mutation-check the idempotency pin: make `merge` append instead of update and
   confirm the pin fails, then restore.
5. Docs, changelog, cases file, then the full `swift test` and
   `python3 tools/lint_limits.py`.

## Risks

- **The endpoint is under the admin prefix.** The dispatch said never admin
  endpoints; the only usage endpoint tob has is `/admin/api/usage`, the one
  `tob omlx status` already calls. Kept rule: no credential-bearing endpoint
  (`/admin/api/stats`), no secret on any output path. Raised for the human at the
  scope gate rather than decided here.
- **Two writers to one file.** The merge rewrites the whole file, so a second
  `tob omlx usage` running concurrently could lose a row. Accepted for a manual,
  human-or-agent-run snapshot; the ledger's flock is not copied here. Named, not
  hidden.
- **Day boundary.** The row is filed under the local calendar day the snapshot ran
  on, while `--range` selects the server's window. A snapshot run just after
  midnight files the previous night's `today` numbers under the new day. Documented
  in `docs/OMLX.md`; changing it would need a server-side timezone decision.

## Constraints consulted

- TOB-1, TOB-2, TOB-4, TOB-6, TOB-8, TOB-9 (hi/tob.md): readable output, stable
  non-interactive output, no secret ever printed, loud plain failures, one command
  per job, tests on the real behaviour.
- REQ-omlx-1 / REQ-omlx-4: the existing client, base URL resolution and range
  vocabulary are reused, not reimplemented.
- REQ-omlx-6: failure handling matches `tob omlx status`.
- REQ-core-41: only the fixed paying map pays XP; `omlx` is not in it.
- File-size and complexity ceilings (`tools/lint_limits.py`): a new 800-line-max file
  rather than growing `Sources/TobKit/Omlx.swift` past its ceiling.
