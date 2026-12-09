---
change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
artifact: requirements
---

-# Requirements

The dashboard's model-team constant SHALL name exactly the currently seated
  oMLX team (GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp,
  Ternary-Bonsai-2.5-27B-mlx-2bit) with their current seats, and SHALL NOT
  present a retired model as a member.
The agent-classifier SHALL map bonsai/ternary-named pi agents to the
  Ternary-Bonsai seat and SHALL fall back to a seated member (never a retired
  key) for unmatched names.
