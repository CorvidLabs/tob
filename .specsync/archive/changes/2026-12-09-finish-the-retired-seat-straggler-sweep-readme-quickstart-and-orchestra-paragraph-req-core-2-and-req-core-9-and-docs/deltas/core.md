---
change: finish-the-retired-seat-straggler-sweep-readme-quickstart-and-orchestra-paragraph-req-core-2-and-req-core-9-and-docs
module: core
---

# Delta — core

## Modified

### REQUIREMENT REQ-core-2

`tob env` SHALL print the machine's local tooling environment: the `TobKit` name and
version (`TobKit 0.5.1`), the one-line environment summary (macOS version + hostname),
the workspace path (`~/Development/_tob`), the vault root (`~/Vault`, the `tob vault`
root, `TOB_VAULT` override), the paths of
the `chough`, `specsync`, and `hc` binaries, and the model-orchestra summary.

Acceptance Criteria:
- Output starts with `🍎 TobKit v0.5.1` followed by the environment summary.
- It prints the fixed canonical paths from `TobKit` (see REQ-core-10) and the orchestra
  block describing the team the roster serves (the shipped default is
  GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit on
  oMLX at `http://127.0.0.1:8000/v1` — see REQ-core-52), including the retired-models note.
- The orchestra block's model names match the loaded roster and `tob omlx status`;
  no retired model appears in the served-team lines (the retired note naming them is
  required).
- It makes no network calls. Satisfies TOB-1, TOB-5.

### REQUIREMENT REQ-core-9

`tob guide` SHALL print a copy-pasteable reference. With no topic it lists the four topics
(`hi`, `specsync`, `chough`, `models`). Each topic page states that the corresponding
binary is run directly — `tob` does not forward `chough`, `specsync`, or `hi` — while
`tob status` and `tob doctor` still call them when building dashboards. `tob guide models`
prints the orchestra summary from the loaded roster plus `tob hc run …` launch examples
for the seated templates (the shipped default names `glm53-orchestrator`,
`qwen4-worker`, and `bonsai-worker`), the note that Pi's subagent package is off, and a
pointer to `tob omlx status` and `docs/MODELS.md`.

Acceptance Criteria:
- `tob guide models` output includes the served models from the loaded roster and
  `http://127.0.0.1:8000/v1`.
- Every launch example names a template present in `herdr-templates/`; no retired
  template (`flint-*`, `qwen38-*`, `deepseek-*`) appears in a launch example.
- An unknown topic prints `Unknown topic: <t> (use hi | specsync | chough | models)`.
- No guide text claims that `tob` forwards chough, specsync, or hi. Satisfies TOB-1.
