# Evidence extracts

Redacted evidence backing the worked examples in the design docs.

- `qwen4-scores.jsonl` — the CURRENT default scorecard (AgentStatus's
  default path); empty until real graded rows land for the seated team. The
  filename stem before `-scores` names the character (`qwen4-scores.jsonl` →
  `qwen4`), so rows attach to the seat they graded.
- `flint-scores.jsonl` — the 9 Flint rows from the 2026-11-20/21 local-model
  bake-off scorecard (`scores.jsonl`), with private `evidence` paths redacted.
  Source: `~/local-ai-bakeoff/onboarding-2026-11-21/scores.jsonl` on the
  authoring machine. These rows are the appendix data in
  `docs/DESIGN-character-layer.md`.
- `qwen38-scores.jsonl` — the 16 graded Qwen3.8-27B rows from the same
  bake-off scorecard (reviewer, checker, writer and review-set rounds),
  same redaction as the Flint rows. Backs the Qwen38 character panel.
- `glm53-scores.jsonl` — the 12 graded GLM-5.3-Flash rows from the same
  scorecard (reviewer, worker, orchestrator, lead and review-set rounds),
  same redaction. Backs the GLM53 character panel.
- `pi-models-redacted.json` — the shape of `~/.pi/agent/models.json` (Pi's
  provider registry), oMLX profile only, model list trimmed, any literal key
  redacted. Keys in the real file are `!security …` Keychain ref forms, never
  literals (TOB-4).
