# Lesson bundle: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob omlx usage records one idempotent daily usage row per model
- **Kind**: Feature
- **Specs**: omlx
- **Paths**: Sources/TobKit/OmlxUsageHistory.swift, Sources/TobKit/Omlx.swift, Sources/tob/Commands/OmlxUsage.swift, Sources/tob/Commands/Omlx.swift, Tests/TobKitTests/OmlxUsageHistoryTests.swift, specs/omlx/omlx.spec.md, specs/omlx/requirements.md, docs/OMLX.md, README.md, changelog.d/2026-12-11-omlx-usage-history.md
- **Acceptance**: tob omlx usage fetches the same oMLX usage report tob omlx status fetches and records one JSON row per (day, model) in the tob usage history file daily.jsonl under the user data directory; running it twice on the same day leaves exactly one row per model holding the later values, with every other day's rows untouched; --json prints the rows it wrote; an unreachable server exits non-zero with a plain message and writes no file; and no API key or secret reaches the file, stdout or stderr.

## Evidence

- Verification commit: `d6922bc8ea3019570c2d6e755f1704b9f8cc65e9`
- Base commit: `f378425e16e74dbf754866de1fb2cb23d8db2d32`
- Verified by: `specsync check --spec core --spec omlx`

## From the change's context.md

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

## From the change's design.md

# Design

No visuals and no new interaction model: this is a CLI subcommand that writes a file,
so there is no prototype. What is decided here is the shape of the record and the
seams.

## The row

One JSON object per line, keys exactly:

```json
{"cache_efficiency":0.25,"completion_tokens":600,"date":"2026-12-11","generation_seconds":14.0,"generation_tps":42.8,"model":"glm-5.3-flash","prompt_tokens":2000,"requests":12,"total_tokens":2600}
```

`date` is the local calendar day the snapshot ran (`yyyy-MM-dd`); `model` is the
oMLX model id. Counts are integers; rates are numbers. Nothing else rides along — no
server metadata, no key, no path.

## The file and the merge

`<tob data>/usage/daily.jsonl`, `$TOB_USAGE` overriding the directory. The merge key
is `(date, model)`: an existing key keeps its position and takes the new numbers, a
new key is appended, and every other row is rewritten byte-for-byte as it was read.
That is what makes a second run on the same day an update rather than a duplicate.

## The seams

- `OmlxClient(baseURL:apiKey:session:)` — the injected transport, defaulting to the
  session it builds today. Same shape as `ComfyUIClient`.
- `OmlxUsageSnapshot.record(url:range:json:session:fileURL:)` — the handler body.
  `run()` calls it with nils and gets the live transport and the real file; the tests
  call it with a URLProtocol-faked session and a temp file. The command's real parse
  and real `run()` are pinned separately against an unreachable server, so the seam
  is never the only thing under test.

## From the change's testing.md

# Testing

## What was run

- `swift test` (full suite): **755 tests, 1 test skipped, 0 failures**, exit 0 — on
  the change branch. That is the pre-change suite (747) plus the 8 new pins below.
- `python3 tools/lint_limits.py`: **clean, exit 0** — "every file under 800 lines,
  every function at complexity 15 or under". The new store is a separate file
  (`Sources/TobKit/OmlxUsageHistory.swift`, ~190 lines) and `Sources/TobKit/Omlx.swift`
  only gained the injected-session seam.
- `chough cases check`: valid, exit 0.

## Red first

`Tests/TobKitTests/OmlxUsageHistoryTests.swift` was written before the store and the
command existed, and the build failed on it — `cannot find 'OmlxUsageRow' in scope`,
`cannot find 'OmlxUsageHistory' in scope` — which is the red for the two pins the
dispatch names.

The idempotency pin was then mutation-checked on its own: with `merge` changed to
append instead of update, `testRecordingTheSameDayTwiceUpdatesOneRowInsteadOfDuplicating`
failed with 4 rows instead of 2 and the stale values (`requests` 12 instead of 20,
`completion_tokens` 600 instead of 950, `generation_tps` 42.8 instead of 44.1). The
merge was restored and the pin passes.

## The pins (`OmlxUsageHistoryTests`, 8)

- `testUsageRowCarriesExactlyTheNinePinnedKeys` — the row schema: exactly `date`,
  `model`, `requests`, `completion_tokens`, `prompt_tokens`, `total_tokens`,
  `generation_tps`, `generation_seconds`, `cache_efficiency`, and a written row reads
  back unchanged.
- `testRowsMapFromTheUsagePayloadAndAbsentFieldsAreZero` — the payload mapping,
  including a model whose timing fields the server omits: 0, never invented.
- `testRecordingTheSameDayTwiceUpdatesOneRowInsteadOfDuplicating` — the idempotency
  pin.
- `testRecordingKeepsOtherDaysAndRecordsEachModelSeparately` — the merge key is
  (date, model); an earlier day is untouched.
- `testAnUnreadableExistingLineIsCountedNotSilentlyDropped` — a corrupt line is
  counted, the readable rows still record.
- `testTheCommandRecordsOneRowPerModelAndPrintsItWithJSON` — the handler the CLI
  runs (`OmlxUsageSnapshot.record`, the same entry point `run()` calls) driven twice
  through a URLProtocol-faked oMLX transport with a temp history file: one row per
  model, `--json` prints them, and no secret on stdout.
- `testTheRealCommandFailsLoudlyAndWritesNothingWhenTheServerIsUnreachable` — the
  real parse and real async `run()` against `http://127.0.0.1:9`: `ExitCode`, and no
  file written.
- `testTheUsageSubcommandIsRegisteredOnTheOmlxGroup` — `tob omlx usage` resolves off
  the `omlx` group; an unknown word under `omlx` is a usage error.

## Limits, stated

- The transport fake is a `URLProtocol`, the repo's established pattern
  (`ComfyUITests`, `ProviderKeysTests`); no live oMLX server and no mock server
  process was used. The command was therefore **not** run against a live server for
  this change: the endpoint, the key path and the 401-for-agents behaviour are taken
  from the existing `tob omlx status` code and from `docs/OMLX.md`'s 2026-11-21
  measurement, not from a live probe in this change.
- The cases definitions live in this change's folder, not `.chough/cases/`:
  `chough cases check` refuses a case that links a requirement the approved delta has
  not materialized yet, and this change is a draft until the scope gate closes.
  `chough cases run` was therefore not run; `chough cases check` passes.

## Where these lessons go

- `specs/omlx/context.md`
