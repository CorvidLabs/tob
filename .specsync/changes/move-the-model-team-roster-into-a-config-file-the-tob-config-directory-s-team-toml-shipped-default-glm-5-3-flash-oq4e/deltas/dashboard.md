---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
module: dashboard
---

# Delta — dashboard

## MODIFIED

### REQUIREMENT REQ-dashboard-1

**The dashboard roster SHALL render from the config-file team roster (the
core module's team.toml), not from a hardcoded constant.** The scorecard
filter and name map SHALL derive from the loaded roster's keys and served
ids; a row naming an unserved model SHALL be marked unseated in the render.
An `hc` terminal's Pi agent SHALL still be mapped to a team member by
terminal name, only when the agent is `pi`: names containing `glm` or
prefixed `orch`/`lead` map to the GLM member's key; containing `qwen` or
prefixed `chk` (which subsumes `check`) map to the Qwen member's key; containing `bonsai` or
`ternary` map to the Ternary-Bonsai member's key; anything else maps to the
default/general member's key (a seated member, never a retired key); non-pi
agents get no mapping. The mapping vocabulary is the shipped default
roster's keys (`glm`, `qwen`, `bonsai`); a roster with other keys still
renders its rows, and its agents group only under this default vocabulary.

**Acceptance Criteria:**

1. DashboardTests pin the render against a fixture roster file (not the
   constant), including the unseated-marking path.
2. The team-constant test becomes a default-constant test (shipped default
   equals the served team).
3. `testModelKeyFromAgentName` pins the mapping: `orch-starling-55` to
   glm, `chk2-starling-55` to qwen, `w-pi-bonsai` to bonsai, `w-pi-tob` to
   qwen, `sh` agent to nil.
