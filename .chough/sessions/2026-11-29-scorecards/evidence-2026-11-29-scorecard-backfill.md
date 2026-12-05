# Scorecard backfill evidence (2026-11-29)

Leif approved in chat ("yes" to the backfill proposal).

- Source of truth: ~/local-ai-bakeoff/onboarding-2026-11-21/scores.jsonl
  (the graded bake-off scorecard Leif's sessions produced).
- Committed 6df2330: docs/evidence/qwen38-scores.jsonl (16 rows),
  docs/evidence/glm53-scores.jsonl (12 rows), README index.
- Redaction matches the flint rows (private evidence paths → "redacted").
- Verified live: `tob agent qwen38 status --scorecard docs/evidence/qwen38-scores.jsonl`
  → Lv 1 · 235/400, review ████░ 4, process █████ 5, review-accuracy 87%.
  glm53 → Lv 1 · 145/400, review ███░░ 3, review-accuracy 70%.
- Known limit, filed for v0.4.1: the panel's default scorecard path is
  hardcoded to flint-scores.jsonl (Tob.swift:1968) — default resolution
  should cover every seat's <seat>-scores.jsonl.
