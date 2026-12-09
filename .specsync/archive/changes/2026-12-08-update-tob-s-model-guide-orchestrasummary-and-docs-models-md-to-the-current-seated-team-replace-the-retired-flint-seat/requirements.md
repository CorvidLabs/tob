---
change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
artifact: requirements
---

# Requirements

- `tob guide models` and `docs/MODELS.md` SHALL name exactly the seated team:
  GLM-5.3-Flash-oQ4e-mtp (orchestrator/second reviewer), Qwen4-35B-A3B-oQ6e-mtp
  (primary reviewer/chat/checker), Ternary-Bonsai-2.5-27B-mlx-2bit (worker;
  full id, the short name 404s) — and SHALL NOT name retired seats
  (Flint, Qwen3.8, Inkling) as current.
- The context-window wording SHALL match the served reality (GLM/Qwen native
  1,048,576; Ternary 262,144; Pi sits at 262,144) or stay silent rather than
  wrong.
