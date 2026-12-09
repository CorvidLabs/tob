---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
module: core
---

# Delta — core

## MODIFIED

### REQUIREMENT REQ-core-52

**The model-team roster SHALL live in the tob config directory's team.toml;
product code SHALL NOT hardcode seat rows.** The shipped default team (written
by `tob onboard`, rendered when the file is absent) is
`GLM-5.3-Flash-oQ4e-mtp` (orchestrator · 2nd review, template
`glm53-orchestrator`), `Qwen4-35B-A3B-oQ6e-mtp` (general agent · reviewer ·
checker · default, templates `qwen4-*`), and `Ternary-Bonsai-2.5-27B-mlx-2bit`
(worker, template `bonsai-worker`; the full id — the short name 404s). Guide
and doc surfaces SHALL name exactly the roster the file carries, using the
ids the server publishes; a row naming an unserved model SHALL be rendered as
unseated, not silently dropped.

**Acceptance Criteria:**

1. `tob guide models` output is byte-derived from the loaded roster (test:
   edit the file, output follows).
2. No seat rows are hardcoded in Sources; grep for the served ids finds only
   the shipped default constant and tests.
3. swift test green including the new loader tests.
