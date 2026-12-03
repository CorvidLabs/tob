---
change: rune-backend-shalls-agent-verbs-default-timeout-kill
---
# Testing

- Full swift test green (458 + new, 0 failures).
- New tests: verb wiring, Herdr-absent default, timeout threading,
  idempotent kill.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-42 | swift test 476/0 (474 baseline + the new wiring/default/timeout/kill/template-runtime/council/read tests). LIVE-proven: `TOB_LIVE_BACKEND=rune bash scripts/live-suite.sh` → PASS cast/send/do-quest/poll/stop/status/ledger-verify (all 7, real oMLX path through the rune backend); the herdr leg also 7/7 (no regression). |
