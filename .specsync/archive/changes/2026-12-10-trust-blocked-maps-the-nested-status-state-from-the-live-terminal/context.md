---
change: trust-blocked-maps-the-nested-status-state-from-the-live-terminal
artifact: context
---

# Context

Grok dogfood round 4 (2026-12-10) MAJOR B: the trust-dialog fix from round 3
keyed the .blocked mapping off the top-level state only. The live capture
(/tmp/grok-df3-out/hc-get-t1sj.json) is top-level state "live" with nested
status.state "blocked" and first_message.sent false — so the live shape
still settled as .error (exit 1) and never reached the exit-9 branch.
