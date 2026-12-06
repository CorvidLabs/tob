---
spec: dashboard.spec.md
---

## Key Decisions

- One rebuild collects every section in a single `DashboardCollector.collect` pass; each source is optional (a missing file or service yields an empty section, never a failed build).
- The team shown maps to the three seated models; terminal-name inference is pi-only.

## Files to Read First

- `Sources/TobKit/Dashboard.swift` — collector, renderer, team mapping.
- `Sources/tob/Commands/` — dashboard command structs.
- `specs/dashboard/requirements.md` — this module's contract.

## Current Status

- Implemented and tested: rebuild loop, data collection (oMLX, agents, downloads, task card, recall, ratings, notes, GitHub, ComfyUI, disk, history), renderer, team mapping (GLM/Qwen4/DeepSeek roster, 2026-12-06).

## Notes

- Capture useful links, investigation notes, and operational context.
