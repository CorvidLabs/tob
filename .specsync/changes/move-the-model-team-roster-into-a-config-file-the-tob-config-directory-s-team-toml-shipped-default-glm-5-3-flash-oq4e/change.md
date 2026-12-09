---
id: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
state: implementing
type: feature
base_commit: 673ac7551bf9e34781c13e43b6f1f4734da88ade
---

# Move the model-team roster into a config file: the tob config directory's team.toml (shipped default = GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit with current seats and templates); tob guide models, the dashboard roster, and tob onboard's seatsTemplate read it; fix the stale seatsTemplate (still Flint+Qwen3.8) and remaining straggler references. Seat swaps become config edits, never code PRs (Leif, structured interview 2026-12-08)

## Intent

Move the model-team roster into a config file: the tob config directory's team.toml (shipped default = GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit with current seats and templates); tob guide models, the dashboard roster, and tob onboard's seatsTemplate read it; fix the stale seatsTemplate (still Flint+Qwen3.8) and remaining straggler references. Seat swaps become config edits, never code PRs (Leif, structured interview 2026-12-08)

## Affected Canonical Specs

- `core`
- `dashboard`
- `quest`

## Acceptance Criteria

- tob guide models, the dashboard roster and onboard's seatsTemplate render from team.toml (config dir, shipped default written on onboard or first read); a seat swap is a config edit with no code change; no source file hardcodes a seat row; all flint/qwen38 stale references gone from the product surface; swift test green

## No-spec Rationale

Not applicable
