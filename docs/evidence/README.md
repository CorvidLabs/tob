# Evidence extracts

Redacted evidence backing the worked examples in the design docs.

- `flint-scores.jsonl` — the 9 Flint rows from the 2026-11-20/21 local-model
  bake-off scorecard (`scores.jsonl`), with private `evidence` paths redacted.
  Source: `~/local-ai-bakeoff/onboarding-2026-11-21/scores.jsonl` on the
  authoring machine. These rows are the appendix data in
  `docs/DESIGN-character-layer.md`.
- `pi-models-redacted.json` — the shape of `~/.pi/agent/models.json` (Pi's
  provider registry), oMLX profile only, model list trimmed, any literal key
  redacted. Keys in the real file are `!security …` Keychain ref forms, never
  literals (TOB-4).
