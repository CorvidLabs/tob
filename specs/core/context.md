---
spec: core.spec.md
---

## Key Decisions

- One command per job; handlers parse arguments and call TobKit functions; TobKit holds the logic and the tests (TOB-7, TOB-8).
- Seats resolve by explicit binding from `~/.config/tob/tob.toml`; the `TOB_SEATS` override names the roster, providers always resolve from the config home (TOB-5 as amended).
- Agent characters earn witnessed XP through the ledger; awards dedup with a daily cap (TOB-10).

## Files to Read First

- `Sources/TobKit/TobKit.swift` — the orchestra summary and shared helpers.
- `Sources/tob/Tob.swift` — command registration and the guide.
- `Sources/TobKit/Seat.swift` / `Sources/TobKit/SeatsConfig.swift` — seat resolution.
- `Sources/TobKit/Quest.swift` — quest and subquest records.
- `specs/core/requirements.md` — this module's contract.

## Current Status

- The command surface (env, projects, quest, guide, status, doctor, hc, agent, harness, ledger, vault) is implemented and tested (552 tests, 1 skipped, 0 failures at the time of the DeepSeek seat swap).
- Worker and deep-reviewer seats run DeepSeek V4.1 Flash Coder; reviewer/checker run Qwen4; orchestrator runs GLM (2026-12-06).

## Notes

- Capture useful links, investigation notes, and operational context.
