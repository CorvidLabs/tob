---
change: tob-omlx-usage-records-one-idempotent-daily-usage-row-per-model
artifact: research
---

# Research

- **What tob already has.** `Sources/TobKit/Omlx.swift` holds `OmlxClient` with
  `fetchStatus()`, `fetchModels()`, `fetchUsage(range:)`, `cacheInfo()` and
  `serviceState()`; `OmlxUsage` / `OmlxUsageModel` already decode the per-model
  numbers this change records (`requests`, `prompt_tokens`, `completion_tokens`,
  `total_tokens`, `generation_tps`, `generation_seconds`, `cache_efficiency`). No new
  decoding was needed.
- **Where a JSONL store lives in this repo.** `EvidenceLedger` writes
  `~/.local/share/tob/ledger/events.jsonl` with a `TOB_LEDGER` override and a
  cross-process lock. This change copies the location and override convention, not
  the hash chain or the lock: a daily usage snapshot has no ordering or tamper
  requirement, and the extra machinery would be unearned.
- **How the repo fakes a server in tests.** `ComfyUITests` (`ComfyUIURLProtocol`) and
  `ProviderKeysTests` (`FakeProviderURLProtocol`) inject a `URLSession` whose
  `protocolClasses` answer from a fixture; no live server and no mock server process.
  The dispatch's "stub the server payload like existing omlx tests do" is this
  pattern — the oMLX tests today only pin formatters and URL building, so the stub is
  new here and follows the two files that already do it.
- **How commands are tested for real.** `TobCommandTests`, `CharacterTests` and
  `PartyCastTests` parse with `parseAsRoot`, cast to `AsyncParsableCommand` and run,
  capturing stdout over file descriptors. A bare `command.run()` resolves to the
  synchronous default, which only ever throws `CleanExit.helpRequest` — the cast is
  what reaches the async handler.
- **Command surface rules.** REQ-core-44 renders help from the registered tree; the
  README command table is hand-written and was updated by hand. XP pays only for the
  fixed paying map (README "Writes only pay"), which does not include `omlx`, so no
  XP change is needed or wanted.
