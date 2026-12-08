---
change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
module: core
---

# Delta — core

## ADDED

### REQUIREMENT REQ-core-52

**The model-team guide surfaces (`tob guide models`, `docs/MODELS.md`) SHALL
name exactly the currently seated oMLX team and SHALL NOT present a retired
model as a current seat.** A seat is current when its weights exist in
`~/.omlx/ready/` and the oMLX server serves it; a guide that names a served
model under a different id than the server publishes (e.g. a short name that
404s) is a guide defect.

**Acceptance Criteria:**

1. `tob guide models` output contains `Ternary-Bonsai-2.5-27B-mlx-2bit` and
   contains no `flint` seat as current.
2. `docs/MODELS.md` seats GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp and
   Ternary-Bonsai-2.5-27B-mlx-2bit with their current herdr templates.
3. The wording-drift tests assert both the presence of current seats and the
   absence of retired ones, and `swift test` is green.
