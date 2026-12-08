## Added

- (none)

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
  block describing the three-model team (GLM-5.3-Flash, Qwen4-35B-A3B, Flint) on
  oMLX at `http://127.0.0.1:8000/v1`, including the retired-models note.
- The orchestra block's model names match the live seats' models and `tob omlx
  status`; the retired Qwen3.8-27B naming does not appear.
- It makes no network calls. Satisfies TOB-1, TOB-5.

## Removed

- (none)
