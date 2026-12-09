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

**Acceptance Criteria:**

1. DashboardTests pin the render against a fixture roster file (not the
   constant), including the unseated-marking path.
2. The team-constant test becomes a default-constant test (shipped default
   equals the served team).
