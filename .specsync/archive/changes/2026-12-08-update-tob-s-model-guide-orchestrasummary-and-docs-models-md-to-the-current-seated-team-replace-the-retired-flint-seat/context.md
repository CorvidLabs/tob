---
change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
artifact: context
---

# Context

`tob guide models` (Sources/TobKit/TobKit.swift `orchestraSummary`) and
`docs/MODELS.md` still seat Flint (`omlx/flint-oQ4e`,
`flint-worker`/`flint-reviewer`). Flint's weights were deleted on Leif's order
(2026-12-06, "I NEED to replace and remove Flint"); the live server serves
GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp and
Ternary-Bonsai-2.5-27B-mlx-2bit (the short name `Ternary-Bonsai-2.5-27B`
returns 404). Found by Grok's read-only test (2026-12-08, MAJOR-2, recorded in
the vault backlog). The wording-drift test
`testGuideModelsLaunchBlockNamesOnlyCurrentSeats` locks seats that are absent
from the guide, so the suite cannot catch this class of drift; it must name the
new seats. The context line ("256K windows (262,144)") is also wrong for
GLM/Qwen: the server reports `max_model_len` 1048576 for both, 262144 for
Ternary. docs/MODELS.md additionally still names Qwen3.8-27B (retired and
deleted 2026-12-04) and omits the DeepSeek worker swap history.
