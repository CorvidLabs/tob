---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
artifact: context
---

# Context

The model-team roster is hardcoded in product code in four places:
`orchestraSummary` (TobKit.swift), `dashboardTeam` (Dashboard.swift), the
onboard `seatsTemplate` (Onboard.swift, still seats Flint + Qwen3.8 — stale
since 2026-12-04/06), and scattered references (Character, Quest, Harness and
AgentCommandHarness doc examples). Every seat swap so far has been a code PR:
the DeepSeek swap (#99, closed superseded today), the guide re-seat and the
dashboard re-seat (both shipped 2026-12-08). Leif decided (structured
interview, 2026-12-08) to move the roster to a config file in the tob config
directory, shipped with the current served team as default, so future swaps
are config edits — no code, no PR, no drift between guide, dashboard, onboard
and reality.

Design note: the config file is a documented, re-readable roster; tob never
writes it except `tob onboard` creating the default on a fresh machine. The
dashboard/guide degrade gracefully when the file names a model the local
server does not serve (marked unseated in the render, not silently dropped).
