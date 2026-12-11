---
change: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model
artifact: tasks
---

# Tasks

1. **Red first** — `Tests/TobKitTests/OmlxUsageHistoryTests.swift` with the schema pin
   and the same-day idempotency pin (done: the file did not compile against a tree
   without `OmlxUsageRow` / `OmlxUsageHistory`).
2. **Store** — `Sources/TobKit/OmlxUsageHistory.swift`: the row type, the file
   location with the `$TOB_USAGE` override, the (date, model) merge, the tolerant
   read that counts unreadable lines, and the atomic write.
3. **Client seam** — `Sources/TobKit/Omlx.swift`: an optional injected `URLSession` on
   `OmlxClient`, default unchanged for every existing caller.
4. **Command** — `Sources/tob/Commands/OmlxUsage.swift`: `OmlxUsageSnapshot`
   (`tob omlx usage`), registered on the `omlx` group in
   `Sources/tob/Commands/Omlx.swift`; `--url`, `--range`, `--json`.
5. **Docs** — `docs/OMLX.md` section, the `README.md` command-table row, and
   `changelog.d/2026-12-11-omlx-usage-history.md`.
6. **Records** — the cases definitions and this change's artifacts and
   `deltas/omlx.md`. The cases file
   (`omlx.usage-snapshot.cases.toml`) is kept in this change's folder, not in
   `.chough/cases/`: `chough cases check` refuses a case that links a requirement the
   approved delta has not materialized yet, and the change is a draft until the scope
   gate closes. It moves to `.chough/cases/` when the requirement exists. Also
   updated: the `specs/omlx/omlx.spec.md` file list (the omlx module owns the omlx
   CLI files).
7. **Checks** — `swift test` (full), `python3 tools/lint_limits.py`,
   `chough cases check`.
