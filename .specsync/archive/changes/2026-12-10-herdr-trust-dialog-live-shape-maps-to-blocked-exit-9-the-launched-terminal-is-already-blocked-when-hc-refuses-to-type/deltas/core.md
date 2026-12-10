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

Clarified by live finding (Grok dogfood round 3, MAJOR 2): the live refusal
shape is `hc run` exiting 0 with `first_message.sent: false` while the
terminal is already `blocked` on the permission dialog - hc refuses to type
into a dialog it must not answer. That shape SHALL surface as the `.blocked`
outcome (exit 9 with the seat, session id and cwd named), never as an error:
the exit-9 branch is the honest one, and the fake-client test SHALL replay
the live shape (`sent: false` + `state: blocked`), not an invented
`sent: true` + later blocked wait.

Acceptance Criteria:

- A herdr template launch whose terminal is blocked on the trust dialog makes
  `tob harness run` exit non-zero fast with a message naming the seat, the
  session id and the cwd to trust (fake-client test replaying the live
  `sent: false` + `state: blocked` shape).
- The herdr path's task delivery order is pinned by a fake-client test:
  template body first, task second - the same order the rune path pins.
