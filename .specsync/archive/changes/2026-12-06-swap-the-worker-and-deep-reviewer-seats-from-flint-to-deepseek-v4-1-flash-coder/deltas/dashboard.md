## Added

### REQUIREMENT REQ-dashboard-5

The team shown SHALL be the three seated models (Leif, 2026-12-06):
`GLM-5.3-Flash-oQ4e-mtp` (seat `orchestrator · 2nd review`),
`Qwen4-35B-A3B-oQ6e-mtp` (seat `checker · reviewer · default`), and
`DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-MLX` (seat `worker`). An `hc`
terminal's Pi agent SHALL be mapped to a team member by terminal name, only
when the agent is `pi`: names containing `glm` or prefixed `orch`/`lead` →
GLM; containing `qwen` or prefixed `chk`/`check` → Qwen; containing
`deepseek` or prefixed `w-` → DeepSeek; anything else → GLM; non-pi agents
get no mapping. (Renamed from `REQ-dash-5`; same requirement, new module-
prefixed ID.)

Acceptance Criteria:
- Pinned by `testModelKeyFromAgentName` in `Tests/TobKitTests/DashboardTests.swift`
  (`orch-starling-55` → glm, `chk2-starling-55` → qwen, `w-pi-tob` → deepseek,
  `dashboard` (sh) → nil).

## Modified

- (none)

## Removed

### REQUIREMENT REQ-dash-5

Superseded by `REQ-dashboard-5` (renamed to the module-prefixed ID) in this
change; its team mapping and name-mapping rules live on there with the
DeepSeek/Qwen4/GLM roster and the updated `testModelKeyFromAgentName` pins.
