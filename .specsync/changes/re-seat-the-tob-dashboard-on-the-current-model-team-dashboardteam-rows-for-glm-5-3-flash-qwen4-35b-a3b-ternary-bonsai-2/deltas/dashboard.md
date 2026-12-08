---
change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
module: dashboard
---

# Delta — dashboard

## ADDED

### REQUIREMENT REQ-dashboard-1

The team shown SHALL be (this requirement supersedes the legacy REQ-dash-5, renumbered to the module-prefix convention) the three seated models (Leif, seats set 2026-12-06,
amended 2026-12-07): `GLM-5.3-Flash-oQ4e-mtp` (seat `orchestrator · 2nd
review`), `Qwen4-35B-A3B-oQ6e-mtp` (seats `general agent · reviewer · checker ·
default`), and `Ternary-Bonsai-2.5-27B-mlx-2bit` (seat `worker`; the full id —
the short name 404s). An `hc` terminal's Pi agent SHALL be mapped to a team
member by terminal name, only when the agent is `pi`: names containing `glm` or
prefixed `orch`/`lead` → GLM; containing `qwen` or prefixed `chk`/`check` →
Qwen; containing `bonsai` or `ternary` → Ternary-Bonsai; anything else → the
general seat (Qwen4) so an unmatched name degrades to a seated member, never a
retired key; non-pi agents get no mapping.

**Acceptance Criteria:**

1. `dashboardTeam` lists the three current models with the seats above and no
   retired member (Flint, Qwen3.8, Inkling, DeepSeek) as current.
2. Pinned by `testModelKeyFromAgentName` in
   `Tests/TobKitTests/DashboardTests.swift` (`orch-starling-55` → glm,
   `chk2-starling-55` → qwen, `w-pi-bonsai` → bonsai, `w-pi-tob` → qwen,
   `sh` agent → nil).
3. The rendered name map covers the three served ids.

## REMOVED

### REQUIREMENT REQ-dash-5

Removed: superseded by REQ-dashboard-1 (renumbered to the module-prefix
convention) with the re-seated team (GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp,
Ternary-Bonsai-2.5-27B-mlx-2bit) and the seated-member classifier fallback.
Approved by Leif ('Yes, approve', structured interview, 2026-12-08) as part of
this change's stated purpose; the old text pinned w-pi-tob → flint, the exact
opposite of the shipped behavior.
