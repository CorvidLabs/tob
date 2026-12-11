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

Clarified by live finding (Grok dogfood round 4, MAJOR B): the trust-blocked
terminal's live capture carries the nested program status, not the top-level
state - `hc get` reports top-level `state: "live"` while `status.state`
carries `"blocked"` with `first_message.sent: false`. The blocked mapping
SHALL key off either shape (top-level state `blocked`, or nested
`status.state` `blocked`), so the live capture settles as `.blocked` (exit
9); a refusal with NO blocked shape anywhere stays an error.

Clarified by live finding (party table, q-3 finding 3): a terminal that
runs no pi process (zsh, grok) has no pi session - its party row's tok/s is
the missing marker, never a rate borrowed from another terminal's session.
Among pi terminals sharing one cwd, each terminal's own `hc get` `created_ms`
anchor selects the session it drives: the session whose header timestamp is
the NEAREST the anchor within the 5-second clock-skew window, so a session
begun up to 5s before its terminal can still be its own (skew tolerance)
while a just-earlier session can never outrank the terminal's own later one
(Grok dogfood round 5, q-8); the FORWARD match has NO upper bound — beyond
+5s the earliest at-or-after session still wins, because pi may launch long
after the terminal was created and that session is the terminal's own
(corvid-agent, PR #123 round 2: a two-sided window dropped it back to the
borrowed newest-writer rate #115 removed). Newest-writer stays the fallback
(rune rows, old captures, no anchor).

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
  session id and the cwd to trust (fake-client test replaying the live
  `sent: false` + `state: blocked` shape).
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
- A terminal whose agent kind is not `pi` (zsh, grok) prints the missing
  marker even when its cwd holds a live session (test pin); two pi terminals
  sharing one cwd each print their own session's rate (test pin).
- A rune launch with a template delivers the template body as the agent's
  first message, matching herdr's dispatch behavior; a test pins it.
- The daemon socket peer-check: a connection whose peer identity cannot be
  determined is closed unread (unit test); a chmod failure on the socket file
  refuses the bind with a plain error (unit test).
- The real seats configuration is not modified by this change, and `hc`'s
  behavior is unchanged.

