---
kind: session
id: 2026-12-08-2026-12-08-reseat-dashboard-team
aliases: [2026-12-08-reseat-dashboard-team]
objective: "Re-seat the dashboard on the current model team: DashboardTeamMember rows and dashboardModelKey still name Qwen3.8 27B and Flint (both retired and deleted); the seated worker is Ternary-Bonsai-2.5-27B-mlx-2bit and the general seat is Qwen4-35B-A3B. Fix the team constant, the model-key classifier, the name-shortening map, and the scorecard filter; update DashboardTests. Reviewer MINOR-5 from the guide change (2026-12-08)."
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
pr: ""
criteria: []
requirements: []
cases: []
design: []
files: []
observations: []
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Read scoped intent and native status, then choose the next action within the authorized scope.
---
# Re-seat the dashboard on the current model team: DashboardTeamMember rows and dashboardModelKey still name Qwen3.8 27B and Flint (both retired and deleted); the seated worker is Ternary-Bonsai-2.5-27B-mlx-2bit and the general seat is Qwen4-35B-A3B. Fix the team constant, the model-key classifier, the name-shortening map, and the scorecard filter; update DashboardTests. Reviewer MINOR-5 from the guide change (2026-12-08).

## Goal

Re-seat the dashboard on the current model team: DashboardTeamMember rows and dashboardModelKey still name Qwen3.8 27B and Flint (both retired and deleted); the seated worker is Ternary-Bonsai-2.5-27B-mlx-2bit and the general seat is Qwen4-35B-A3B. Fix the team constant, the model-key classifier, the name-shortening map, and the scorecard filter; update DashboardTests. Reviewer MINOR-5 from the guide change (2026-12-08).

## Where it stands

## Decisions and why

## What was verified

## Open threads

## Timeline

- 2026-12-08T22:43:56Z · start · intent → intent · 2026-12-08-reseat-dashboard-team ^t-b2d0da
  - revision: 312f45cc6879cedcee0dddc572f6f11fbb06106b
  - by: unknown agent (hc t14z)
- 2026-12-08T22:52:48Z · direct-native-write · intent → intent · re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2's lifecycle records changed outside Chough: state.json changed; state stays draft ^t-7feb2d
  - native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
  - revision: 6813e5cdee40be1a2ab0c70699130f25b809d7ce
  - direct_write:
    - change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
    - files:
      - state.json: changed
    - before_state: draft
    - after_state: draft
  - by: unknown agent (hc t14z)
- 2026-12-08T22:52:48Z · advance · intent → design · Definition approved by Leif ('Yes, approve'); implementation starts ^t-08c736
  - native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
  - revision: 6813e5cdee40be1a2ab0c70699130f25b809d7ce
  - by: unknown agent (hc t14z)
- 2026-12-08T22:52:48Z · advance · design → plan · Definition approved by Leif ('Yes, approve'); implementation starts ^t-c4fd27
  - native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
  - revision: 6813e5cdee40be1a2ab0c70699130f25b809d7ce
  - by: unknown agent (hc t14z)
- 2026-12-08T22:52:48Z · advance · plan → build · Definition approved by Leif ('Yes, approve'); implementation starts ^t-622c80
  - native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
  - gate: native:approved
  - revision: 6813e5cdee40be1a2ab0c70699130f25b809d7ce
  - by: unknown agent (hc t14z)
- 2026-12-09T00:50:51Z · direct-native-write · build → build · re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2's lifecycle records changed outside Chough: state.json changed, verification.json added, verification-attempts.json added; state approved → verifying ^t-7f6330
  - native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
  - revision: d6bc17906322e7b2a2a2c9322c627bc337bfef00
  - direct_write:
    - change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
    - files:
      - state.json: changed
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t14z)
- 2026-12-09T00:50:51Z · direct-native-write · build → build · re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2's lifecycle records changed outside Chough: state.json removed, approvals.json removed, verification.json removed, verification-attempts.json removed; state verifying → none ^t-2c3fc4
  - native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
  - revision: d6bc17906322e7b2a2a2c9322c627bc337bfef00
  - direct_write:
    - change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
    - files:
      - state.json: removed
      - approvals.json: removed
      - verification.json: removed
      - verification-attempts.json: removed
    - before_state: verifying
    - after_state: none
  - by: unknown agent (hc t14z)
- 2026-12-09T00:50:51Z · advance · build → test · Review round 1 (qwen4-reviewer): BLOCKING contradictory-legacy-requirement found; REMOVED delta recorded with Leif's re-approval; M-1 team constant pinned by test; M-2 evidence corrected; minors fixed; 590 tests 0 failures ^t-51ad65
  - native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
  - gate: native:archived
  - revision: d6bc17906322e7b2a2a2c9322c627bc337bfef00
  - by: unknown agent (hc t14z)
- 2026-12-09T00:50:52Z · advance · test → accept · Leif's scoped review recorded as pass ('Approve + ship', structured interview 2026-12-08) ^t-2de3a8
  - native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
  - gate: native:archived
  - revision: d6bc17906322e7b2a2a2c9322c627bc337bfef00
  - by: unknown agent (hc t14z)
- 2026-12-09T00:50:52Z · advance · accept → done · Change shipped and archived ^t-5cba44
  - native_change: re-seat-the-tob-dashboard-on-the-current-model-team-dashboardteam-rows-for-glm-5-3-flash-qwen4-35b-a3b-ternary-bonsai-2
  - gate: native:archived
  - revision: d6bc17906322e7b2a2a2c9322c627bc337bfef00
  - by: unknown agent (hc t14z)
