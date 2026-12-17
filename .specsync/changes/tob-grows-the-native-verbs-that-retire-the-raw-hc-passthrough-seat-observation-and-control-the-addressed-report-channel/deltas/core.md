## Added

### REQUIREMENT REQ-core-63

tob SHALL answer the conductor's every-cycle seat loop through its own verbs,
over the seat's resolved backend, with no raw `hc` on the path:
`tob agent <name> read [--lines N]` (the seat's live terminal — screen, plus
history), `tob agent <name> wait [--timeout S]` (the session-level settle,
"wait until it stops working": an idle session answers at once with `.done`,
a blocked one is the human gate 9, an unsettled wait is the honest 124 with
the session named and the next commands), `tob agent <name> interrupt` (the
stop key — the current turn stops, the session keeps running), and
`tob agent <name> rm` (the seat's finished terminal(s); a live one is
refused — stop it first, the verb never stops a session to remove it).
`tob agent <name> send --address <t>` SHALL deliver one turn and settle
against a named live session — the report channel — and SHALL never take the
spawn-if-needed leg, so a report can no longer duplicate the seat's session.
The session-level wait's idle settle SHALL map to `.done`, never the
turn-level `.unobserved`. hc's `not_found` failure on these verbs SHALL
surface as a plain one-line refusal naming the target and where to look,
never the raw JSON blob. Rune-bound seats SHALL refuse the turn-level verbs
plainly and name the daemon surface that answers (`tob daemon rune status` /
`tob daemon rune stop`); the addressed send on a rune seat SHALL refuse
plainly when the daemon is not serving. Satisfies TOB-15.

#### Acceptance Criteria

- AC1: each verb drives through the real command handler against a fake hc
  whose shapes are live captures, asserting exit codes (0/1/2/3/9/124), the
  honest lines, and the side effects — no spawn for an addressed send, no
  removal of a live terminal, no backend call for a refused verb (tests).
- AC2: an idle session's session-level wait answers at once with `.done`
  (exit 0) on both the agent and the task surface; the unsettled wait is the
  honest 124 naming the session and the next commands (test).
- AC3: the rune refusals name the daemon surface that answers, and the
  daemon-up addressed send lands the report on the daemon-owned session
  (test).
- AC4: a vanished terminal (hc `not_found`) refuses plainly on every session
  verb, never as a raw harness blob (test).
- AC5: reads and waits never pay XP; interrupt and rm pay
  (`usage:agent-interrupt:<seat>`, `usage:agent-rm:<seat>`) (test).

#### Source

Criterion TOB-15 (hi/tob.md, Leif 2026-12-11: "TOB first always"): the
seat observation/control loop and the report channel are inventory plan steps
1-2 (/tmp/q14-inventory/INVENTORY.md, q-14-1). The idle→done mapping and the
plain not_found refusals close REVIEW-q142 findings F4 and F5.

### REQUIREMENT REQ-core-64

tob SHALL provide the `tob task` family for one-off non-seat command runs
(the cargo/test/CI runs that used to go through the raw `hc run` passthrough)
over the Harness trait: `run` (spawn; `--bg` comes back at once, the
foreground waits for the command's exit and passes its exit code through —
124 is the honest "still running", hc's own convention), `read` (the task
terminal's screen and history), `wait` (the exit of a command run started
elsewhere), `stop` (idempotent kill) and `rm` (a finished terminal; hc
refuses a live one). A task is not a seat: no template, no runtime, no
roster. The family SHALL honor the `[agents] max_live` cap (fail closed,
refused before the writer guard is claimed) and the one-writer-per-checkout
guard with the session-scoped hold of REQ-core-56. Backend: the herdr backend
when the Herdr install is present, the daemon-owned rune backend when the tob
daemon is serving (its sessions survive the conductor; it needs `--name` and
`--bg`), and an honest refusal when neither answers. hc's `not_found` failure
on these verbs SHALL surface as a plain refusal, never the raw JSON blob.
XP: `task run`, `task stop` and `task rm` pay (`usage:task-run:<hash-of-command>`,
`usage:task-stop:<target>`, `usage:task-rm:<target>` — a removal changes
state, like `agent rm`); the reads and the wait never pay. Satisfies TOB-15.

#### Acceptance Criteria

- AC1: the five verbs drive through the real command handler against a fake
  hc, asserting exit codes, the honest lines and the argv the trait receives
  (tests).
- AC2: `task run` at the cap exits non-zero naming `N of M` before the guard
  is claimed and spawns nothing; an unknown live count fails closed; with
  headroom under the cap the run proceeds (tests).
- AC3: the writer guard refuses a held checkout; two concurrent `tob task run
  --bg` into one checkout — the second refuses while the first session is
  live and spawns nothing; a settled hold is pruned by the next run into the
  checkout (tests).
- AC4: the foreground run passes the command's own exit code through; the
  wait bound is the honest 124 and keeps the checkout held under the
  session; an idle settle is `.done` (tests).
- AC5: the paying verbs key `usage:task-run:<12-hex hash>`,
  `usage:task-stop:<target>`, `usage:task-rm:<target>`; the reads and the
  wait never pay (test).

#### Source

Criterion TOB-15; inventory plan step 3 (the task family — "the single
largest missing piece"). The session-scoped hold closes REVIEW-q142 finding
F1; the plain not_found refusals F5; the `task rm` pay symmetry F3 (Leif's
2026-12-16 decision named the family `task`; the pay list follows the
inventory's stated principle that state-changing verbs pay, like `agent rm`).

## Modified

### REQUIREMENT REQ-core-56

One writer per checkout: `tob harness run` SHALL refuse a cwd whose git
directory is already held by the orchestrator or another live agent session
(checked from the git directory's state — holder records scoped by pid and
boot id with stale entries ignored — not from a lock file an agent may
skip); the refusal names the holder. Each worker gets its own worktree.
The `tob task` family SHALL honor the same guard with a hold that follows
the task, not the spawning process: a foreground run holds the checkout for
the run's duration; a backgrounded run (`--bg`) — or a foreground run whose
wait bound fired, the task still alive — holds the checkout under the
session's name or address, and a second task run into that checkout SHALL be
refused while the hold is live (the refusal names the holding session and
the commands that answer: wait, stop, or its own worktree). A settled hold
(the session's terminal is gone) SHALL be pruned by the next task run into
the checkout, which answers the session's liveness through the backend; when
the backend cannot be asked, nothing is pruned and the hold refuses (fail
closed). Known limit, stated honestly: `tob harness run` claims the same
pid-keyed guard but does not consult task session holds.

Acceptance Criteria:

- A second `tob harness run` into a checkout whose git dir is held is refused
  with a message naming the holder (test).
- A stale holder record (dead pid or previous boot) does not refuse (test).
- The writer's own holder record does not refuse itself on a retry within
  the same process (test).
- Two concurrent `tob task run --bg` into one checkout: the second is
  refused while the first session is live, and spawns nothing (test).
- A foreground task run whose wait bound fired (124) keeps the checkout held
  under the session; a later task run into that checkout is refused while
  the session is live and proceeds once the session is gone (the settled
  hold is pruned) (test).

### REQUIREMENT REQ-core-62

The control plane's operational view SHALL be `tob agents`: it SHALL list the
live agents from the two independent sources — the daemon's rune sessions
(the daemon seam's `status` op) and herdr terminals (`hc ls --json`) — one
row per agent naming its state and source. Each source SHALL degrade
independently and honestly: a source that cannot be asked SHALL render a
plain reason line and SHALL never silently disappear the other source's rows
or hang. `tob agents` SHALL additionally answer `--json` — one sorted-key
JSON object: every row with its session address (herdr terminals), the cap
view (cap, live count, headroom, count_known), and each unavailable source's
reason — and `--all`, which adds the finished herdr terminals (marked; they
never count against the cap). An encode failure of that JSON surface SHALL
be a plain refusal on stderr with a non-zero exit and print nothing — never
an empty object standing in for a broken one. The global concurrency cap
SHALL live in the tob config's `[agents] max_live`; unset or absent SHALL
mean no cap (the current behavior), and an unparseable value SHALL be
refused with a plain message, never guessed. When a cap is set, the report
SHALL name the cap, the live count and the headroom; when none is set it
SHALL say so. `tob harness run` SHALL refuse when the live count is at or
over the cap, with a plain message naming the cap, the live count and the
live holders, and the refusal SHALL happen before the checkout writer guard
is claimed. The cap SHALL fail closed: when a cap is set and either source
cannot be asked, the live count is UNKNOWN and the harness run SHALL refuse
naming the cap and each unavailable source's reason (a down source must
never zero the count and let every run slip past the cap). A quoted
`max_live = "N"` SHALL be accepted as the number N. The refusal SHALL be
pinned at the real command level — the binary exits non-zero and claims no
writer-guard record (the #119 reachable lesson). (Control-plane FRD FR-1 +
FR-2; the queue and daemon drain are FR-3 + FR-4, a later slice. Satisfies
TOB-12.)

Acceptance Criteria:
- `tob agents` renders one row per live agent with state and source, plus a
  reason line per unavailable source, plus the cap/headroom line (or the
  no-cap line).
- `AgentsLive.maxLive` reads `max_live` from the `[agents]` table: set, empty,
  absent and garbage-covered by pins; garbage refuses as
  `SeatsError.invalidAgentsCap`.
- `tob harness run` at the cap exits non-zero naming `N of M`, every live
  holder with its source, and `max_live`.
- The `agents` command is pinned on the registered surface.
- `tob agents --json` prints one sorted-key object whose rows carry their
  session address, with `count_known` and every unavailable source's reason;
  with both sources answering the count is known and both rows appear
  (test).
- `tob agents --all --json` adds the finished terminals marked, and they
  never count against the cap (test).
- The JSON surface's UTF-8 seam refuses data that is not valid UTF-8 with a
  plain error instead of substituting `{}` (test).

#### Source

Criterion TOB-12; the `--json`/`--all` agent-facing surfaces are inventory
plan step 1. The encode-failure honesty closes REVIEW-q142 finding F7. The
task family's cap honor is REQ-core-64; the cap itself is unchanged here.

## Removed

None. The raw `hc` passthrough (`struct Hc`) is NOT removed by this change:
its deletion is inventory step 6, a declared follow-up once these verbs prove
out (TOB-15 endgame), and the session's step-1-4 scope excludes it.

#### Note on XP (REQ-core-41, unchanged)

The new paying verbs (`task run`, `task stop`, `task rm`, `agent interrupt`,
`agent rm`, `harness run`) are instances of REQ-core-41's existing general
rule — a tob command that WRITES and exits 0 records one witnessed usage row
keyed `usage:<verb>:<target>` off the parse — so REQ-core-41's text does not
change. The verb set and the pay/no-pay split follow the q-14-1 inventory
step 4 and Leif's 2026-12-16 decision (harness-run pays YES); the `task rm`
symmetry follows REVIEW-q142 F3 (a removal changes state, like `agent rm`).