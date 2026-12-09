---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
artifact: research
---

# Research

## How seat swaps have gone so far (the case for the config file)

- 2026-11-21: team set in code (GLM/Qwen3.8/Flint).
- 2026-12-04: Qwen3.8 → Qwen4 swap — touched guides, templates, specs.
- 2026-12-06: Flint → DeepSeek — PR #99, six review rounds, never merged;
  superseded the same week.
- 2026-12-08: guide re-seat + dashboard re-seat (two full lifecycles in one
  day) — and the onboard seatsTemplate was STILL stale afterwards.

Pattern: every swap is a multi-file code PR with drift risk, and the
long-tail surfaces (onboard template, straggler doc comments) keep getting
missed. A single config file collapses all of them.

## TOML choice

tob already reads TOML config (`~/.config/tob/tob.toml` seats section);
team.toml mirrors that shape (rows with key/label/modelID/seat/template/role)
so one parser pattern serves both. Codable TOML decoding via the existing
TOMLDecoder dependency used for tob.toml.

## Degradation design

A row naming an unserved model is marked unseated in renders (guide + dashboard)
rather than dropped: the operator sees the drift instead of the file silently
diverging from the server. tob omlx status remains the ground truth.

## Alternative rejected

Stripping the roster from the product entirely (guide → generic omlx status).
Rejected by Leif in the same interview: the at-a-glance roster is worth
keeping; making it config keeps the public surface honest without baking
personal setup into code.
