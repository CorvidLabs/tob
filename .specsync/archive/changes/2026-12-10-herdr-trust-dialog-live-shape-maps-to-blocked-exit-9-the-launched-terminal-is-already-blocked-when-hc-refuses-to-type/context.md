---
change: herdr-trust-dialog-live-shape-maps-to-blocked-exit-9-the-launched-terminal-is-already-blocked-when-hc-refuses-to-type
artifact: context
---

# Context

Grok dogfood round 3 (release v0.6.0, report /tmp/grok-dogfood-3-report/REPORT.md,
MAJOR 2): a live herdr launch blocked on pi's Trust dialog exits 1, not 9, and
the message does not name the seat or the cwd. The live shape differs from the
shipped fake: `hc run` exits 0 with `first_message.sent: false` (hc refuses
to type into the dialog) while the terminal is already `blocked`;
`launchPlan` mapped that to `.error` → exit 1, and the exit-9 branch shipped
in the trust-dialog change was never reached. The shipped fake-hc test replayed
an invented `sent: true` + later blocked wait, so the pin did not cover the
live shape. Leif approved the fix order ("yes", pi chat 2026-12-09).
