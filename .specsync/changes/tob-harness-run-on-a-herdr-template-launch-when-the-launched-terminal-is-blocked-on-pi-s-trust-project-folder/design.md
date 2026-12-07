---
change: tob-harness-run-on-a-herdr-template-launch-when-the-launched-terminal-is-blocked-on-pi-s-trust-project-folder
artifact: design
---

# Design

- Blocked-on-trust is an honest outcome, not an error to retry: the harness
  reports .blocked with the cwd named, exits 9, and the caller (orchestrator)
  either pre-trusts the cwd or re-dispatches. No dialog auto-answering: the
  trust decision is a human/security boundary, and answering it in code would
  grant code-execution permissions silently.
- Delivery pin: the herdr fake-client test asserts the launch payload is
  [template-body, task] like the rune pin, so a dialog-swallowed task can
  never pass silently again.
