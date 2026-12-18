---
change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
artifact: docs
---

# Docs

- `changelog.d/2026-12-16-q-14-2-native-verbs.md` — the change's entry,
  carried and updated with the review fixes: the task-guard paragraph now
  describes the session-scoped hold honestly, the XP section lists `task rm`,
  and a "Changed (refusals)" bullet covers the plain not_found refusals and
  the `--json` encode honesty.
- Help text: every new verb's `Abstract`/`discussion` states the honest
  behavior (what it waits for, what 124 means, what a refusal names); the
  `task` family doc comment spells out the guard hold semantics.
- `AgentSession.swift` doc nit fixed: `rm` is documented as refusing a live
  session, not stopping it first (matching the implemented behavior).
- Out of scope (declared): README, docs/, and the roster templates' step-5
  wiring ("run `hc`/`tob harness`") — inventory plan step 5, a separate
  slice.
