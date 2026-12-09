# Delta - core

## Modified

### REQUIREMENT REQ-core-54

The tob daemon SHALL own persistent rune sessions: a rune seat launched
through the daemon SHALL keep working after the launching tob process exits,
and SHALL be listed with its state by `tob agent status`. Any tob command that
needs the daemon SHALL start it on demand, idempotently: when the daemon is
already running a second start is a no-op, not an error.


Hardened by the Grok external audit (2026-12-07): the daemon rune socket
serves commands as the daemon's user, so a connection whose peer identity
CANNOT be determined (`getpeereid` fails) SHALL be closed unread, not served;
the socket file's `chmod(0o600)` failure SHALL be an error, never an ignored
result. The daemon-ownership acceptance criterion "keeps working after the
launching tob process exits" SHALL be pinned by a real second-process test:
one process spawns through the daemon socket, a different process reads the
session's status. All other REQ-core-54 acceptance criteria are unchanged.

Acceptance Criteria:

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

## Added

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

### REQUIREMENT REQ-core-57

A recorded human approval SHALL bind to exactly one change by digest: the
record carries the change id, the approved delta digests at approval time,
the approver's words verbatim, where the words were spoken (session id,
message, time), and who recorded them. A quotation that cannot be resolved
to the approver's own message in that place SHALL be treated as a fabricated
approval: the record is void and is a gate violation.

- Scope words ("yes", "go ahead", "approved") close only the gates the
  question named; a scope approval does not close a review gate, and a review
  verdict does not close a scope gate.
- An agent SHALL NOT record, relay, or fill in any part of an approval the
  human did not state; recording an agent's own words as the approver's is a
  fabrication.
- Re-approval after a send-back binds to the new definition's digests; the
  prior approval's record stays in history, marked superseded.

Acceptance Criteria:

- A recorded approval row carries change id, delta digests, verbatim words,
  place and recorder (chough gate record round-trip test or recorded-evidence
  inspection).
- An approval quotation that does not resolve to the approver's own message in
  the named place is rejected, and the change is sent back.

### REQUIREMENT REQ-core-58

A verification claim SHALL store, with the change that makes it: the raw
summary line of the test runner (e.g. `Executed N tests, with M failures`),
the exit code, the working-tree SHA the run ran at, and the command line that
produced it. A claim that cannot produce these fields is `not-run`, never
`passed`. A suite-level claim (`swift test` green) SHALL come from a full
run, not a filtered subset, and the recorded SHA must be an ancestor-reachable
state of the tree the evidence describes.

- A review verdict recorded against artifacts other than the code under
  review (e.g. an evidence line recorded against a docs commit instead of the
  reviewed HEAD) SHALL be rejected as misbound evidence.
- Filtered or targeted test runs MAY be recorded as supporting observations,
  but never as the suite-level gate evidence.

Acceptance Criteria:

- A verification evidence row carries the raw summary line, exit code, SHA and
  command; a row missing any of them is `not-run` (recorded-evidence
  inspection of this change's own testing.md).
- The suite-level evidence line in this change's testing.md comes from a full
  unfiltered `swift test` run at the recorded SHA.
