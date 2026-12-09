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

Hardened by the Grok external audit (2026-12-07): the daemon rune socket
serves commands as the daemon's user, so a connection whose peer identity
CANNOT be determined (`getpeereid` fails) SHALL be closed unread, not served;
the socket file's `chmod(0o600)` failure SHALL be an error, never an ignored
result. The daemon-ownership acceptance criterion "keeps working after the
launching tob process exits" SHALL be pinned by a real second-process test:
one process spawns through the daemon socket, a different process reads the
session's status. All other REQ-core-54 acceptance criteria are unchanged.

Acceptance Criteria:

- A herdr template launch whose terminal is blocked on the trust dialog makes
  `tob harness run` exit non-zero fast with a message naming the seat, the
  session id and the cwd to trust (rg + fake-client test verified).
- The herdr path's task delivery order is pinned by a fake-client test:
  template body first, task second - the same order the rune path pins.
- A rune seat spawned via the daemon survives its caller: after the spawning
  process exits, the session still runs and answers, and `tob agent status`
  shows it with its state — pinned by a test where the spawn happens in one
  process and the status read in a different process.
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
- The daemon socket peer-check: a connection whose peer identity cannot be
  determined is closed unread (unit test); a chmod failure on the socket file
  refuses the bind with a plain error (unit test).
- The real seats configuration is not modified by this change, and `hc`'s
  behavior is unchanged.

### REQUIREMENT REQ-core-56

One writer per checkout: `tob harness run` SHALL refuse a cwd whose git
directory is already held by the orchestrator or another live agent session
(checked from the git directory's state — holder records scoped by pid and
boot id with stale entries ignored — not from a lock file an agent may
skip); the refusal names the holder. Each worker gets its own worktree.

Acceptance Criteria:

- A second `tob harness run` into a checkout whose git dir is held is refused
  with a message naming the holder (test).
- A stale holder record (dead pid or previous boot) does not refuse (test).
- The writer's own holder record does not refuse itself on a retry within the
  same process (test).
