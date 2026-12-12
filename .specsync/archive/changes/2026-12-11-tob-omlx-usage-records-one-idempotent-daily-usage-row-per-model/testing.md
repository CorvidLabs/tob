---
change: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model
artifact: testing
---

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
