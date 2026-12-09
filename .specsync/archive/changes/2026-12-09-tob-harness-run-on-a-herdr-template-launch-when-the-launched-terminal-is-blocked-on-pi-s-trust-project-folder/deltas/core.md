# Delta - core

## Modified

### REQUIREMENT REQ-core-54

The tob daemon SHALL own persistent rune sessions: a rune seat launched
through the daemon SHALL keep working after the launching tob process exits,
and SHALL be listed with its state by `tob agent status`. Any tob command that
needs the daemon SHALL start it on demand, idempotently: when the daemon is
already running a second start is a no-op, not an error.

Clarified by live finding (t1r9, the bench-kit worker dispatch): a herdr
template launch that lands blocked on pi's Trust-project-folder dialog SHALL
fail fast with an honest message naming the seat, the session id and the cwd
to trust - the seat is never left silently blocked with the task undelivered.
Once the dialog is answered the task SHALL reach the worker as its first user
turn (the delivery order the rune path already pins: template body, then
task). The trust dialog itself is never auto-answered by tob code.

Acceptance Criteria:

- A herdr template launch whose terminal is blocked on the trust dialog makes
  `tob harness run` exit non-zero fast with a message naming the seat, the
  session id and the cwd to trust (rg + fake-client test verified).
- The herdr path's task delivery order is pinned by a fake-client test:
  template body first, task second - the same order the rune path pins.
- The rune path and hc itself are unchanged by this clarification.
- The full `swift test` suite stays green and `tools/lint_limits.py` stays
  clean at the change tip.

Rationale: live-found dispatching the bench-kit worker on a fresh clone - the
worker answered the trust dialog itself and never received the task.
