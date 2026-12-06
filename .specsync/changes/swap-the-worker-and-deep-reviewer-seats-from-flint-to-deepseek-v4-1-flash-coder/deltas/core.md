## Added

- (none)

## Modified

### REQUIREMENT REQ-core-43

Tob SHALL provide `tob onboard` (Sources/tob/Onboard.swift) that takes a
fresh Apple Silicon Mac with a local model server (oMLX first; any
OpenAI-compatible endpoint the user configures second; never a silent cloud
default, TOB-5) to a working seated party in under five minutes: doctor
checks (server reachable, a model listed, tob binaries found), a seats config
written with user approval (or `--yes` defaults), one real quest driven
through the real backend, the first witnessed XP row recorded in the ledger,
and `tob ledger verify` passing — ending with a printed summary of what was
proven and where every artifact lives. The fresh-Mac roster SHALL seat the
worker and deep reviewer on the current local coder model (as of 2026-12-06:
`deepseek-worker` / `deepseek-reviewer` against
`omlx/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-MLX`), the primary reviewer and
checker on Qwen4, and the orchestrator on GLM, with no retired model named by
any template the onboard run writes. Every onboard step that cannot be
completed SHALL stop with a plain named reason (TOB-6), leaving no
half-written config; a re-run starts clean.

Acceptance Criteria:
- On a temp HOME with the live oMLX server, `tob onboard` completes inside
  five minutes, ends with `tob ledger verify` green, and prints the summary.
- With the server unreachable, onboard stops at the doctor step with a plain
  reason and writes no seats config.
- With the user declining the seats write, onboard stops cleanly; a re-run
  starts from scratch without stale state.
- The first witnessed XP row is visible in `tob ledger list` and the character
  panel after onboard.
- A fresh `tob onboard` writes a roster whose worker seat is `deepseek`
  (template `deepseek-worker`, model
  `omlx/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-MLX`) and whose reviewer seat
  resolves Qwen4.
- The onboard seats and providers templates still load through the strict
  `ProviderRegistry.load`, and every roster seat resolves (test).
- No shipped code, template, help text, or current-seat doc row directs a user
  to `flint-worker`, `flint-reviewer`, `flint-writer` or `omlx/flint-oQ4e`.
