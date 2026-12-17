---
id: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
state: verifying
type: feature
base_commit: 5202e95f89e212b6b86bc93b0df5c1e6f765a4d3
---

# Tob grows the native verbs that retire the raw hc passthrough: seat observation and control, the addressed report channel, the task family with a session-scoped checkout writer hold, and the XP hooks for them

## Intent

tob grows the native verbs that retire the raw hc passthrough: seat observation and control, the addressed report channel, the task family with a session-scoped checkout writer hold, and the XP hooks for them

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Every new verb works through the real command handler against the fake hc: correct exit codes (0/1/2/3/9/124), honest refusal lines, and no side effect on a refusal (an addressed send never spawns, rm never removes a live terminal). Two concurrent 'tob task run --bg' into one checkout: the second refuses while the first session is live; a settled hold is pruned by the next run. An idle session's session-level wait answers at once with .done on both surfaces. hc not_found refuses plainly, never as a raw JSON blob. 'agents --json' never prints an empty object on an encode failure. XP: task run/stop/rm, agent interrupt/rm and harness run pay; reads and waits never pay. Full suite green (895 tests, 0 failures at the recorded run) and fledge lint clean.

## No-spec Rationale

Not applicable
