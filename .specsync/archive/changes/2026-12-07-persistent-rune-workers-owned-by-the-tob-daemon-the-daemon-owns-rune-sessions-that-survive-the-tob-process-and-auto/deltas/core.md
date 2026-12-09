# Delta — core

## Added

### REQUIREMENT REQ-core-54

The tob daemon SHALL own persistent rune sessions: a rune seat launched
through the daemon SHALL keep working after the launching tob process exits,
and SHALL be listed with its state by `tob agent status`. Any tob command that
needs the daemon SHALL start it on demand, idempotently: when the daemon is
already running a second start is a no-op, not an error.

Acceptance Criteria:
- A rune seat spawned via the daemon survives its caller: after the spawning
  process exits, the session still runs and answers, and `tob agent status`
  shows it with its state.
- `tob daemon` start is idempotent: starting an already-running daemon is a
  no-op that exits 0; a stopped daemon is started transparently by the first
  command that needs it.
- `tob agent status` prints one row per live seat across both backends with
  columns: name, backend (rune or herdr), state, and tok/s. Herdr rows come
  from `hc ls` sampling; rune rows come from the daemon's rune sessions.
- Each row's tok/s comes from that session itself (PiSessionUsageSampler over
  the driven pi session JSONL), never from oMLX machine-wide counters; a
  session with no rate yet prints a missing marker, not a guess.
- A rune launch with a template delivers the template body as the agent's
  first message, matching herdr's dispatch behavior; a test pins it.
- The real seats configuration is not modified by this change, and `hc`'s
  behavior is unchanged.

Rationale: piece 2 of the rune party flip. The bench proved rune parity on
rates but exposed that rune launches skip the template body, and rune sessions
died with their caller. Both must land before bench 2 and before any seat
defaults flip.