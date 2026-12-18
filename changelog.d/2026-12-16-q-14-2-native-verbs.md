# Changelog — q-14-2: the tob-native verbs for seat observation, control and task runs

- **Added**: `tob agent <name> read [--lines N]`, `tob agent <name> wait [--timeout S]`,
  `tob agent <name> interrupt` and `tob agent <name> rm` — the every-cycle
  observation/control path a conductor drove through raw `hc` is now recorded tob
  verbs over the seat's own backend (TOB-15). `read` prints the seat's live terminal
  (screen, plus history with `--lines`); `wait` is the session-level settle (`hc wait`
  semantics — an idle session answers at once, an unsettled wait is the honest 124);
  `interrupt` presses the stop key and reports hc's outcome; `rm` removes the seat's
  FINISHED terminal(s) and refuses while one is live. Rune-bound seats refuse the
  turn-level verbs plainly and name the daemon surface that answers.
- **Added**: `tob agent <name> send --address <t>` — the report channel: one send and
  settle against a named live session, never the spawn-if-needed leg, so a report can
  no longer duplicate the seat's session.
- **Added**: the `tob task` family — `run`, `read`, `wait`, `stop`, `rm` — for the
  one-off non-seat command runs (the cargo/test/CI runs) that used to go through the
  raw `hc run` passthrough. `task run` honors the same `[agents] max_live` cap
  (fail closed, refused before the writer guard is claimed) and the same
  one-writer-per-checkout guard as `tob harness run`: a backgrounded task — or a
  foreground one whose wait bound fired — holds the checkout under the session's
  name/address until the session settles or exits, and a second task run into that
  checkout is refused while the hold is live (a hold is pruned only when its
  session is positively settled — finished, or no longer listed by the backend —
  a blocked or idle session keeps its hold); the foreground wait passes the
  command's own exit code through (124 = still running). Backend: herdr when the
  Herdr install is present, the daemon-owned rune backend when the tob daemon is
  serving (needs `--name` and `--bg`), an honest refusal when neither answers.
- **Added**: `tob agents --json` (one sorted-key JSON object: every row with its
  session address, the cap view, `count_known`, and each unavailable source's reason)
  and `tob agents --all` (finished herdr terminals, marked, never counted against the
  cap).
- **Changed (XP)**: `tob harness run` now pays `usage:harness-run:<seat>` (the
  pre-existing pay gap the q-14-1 inventory settled), and the new state-changing verbs
  pay: `task run` (`usage:task-run:<hash-of-command>`), `task stop`, `task rm`
  (a removal changes state, like `agent rm`), `agent interrupt`, `agent rm`. The
  observation reads and waits never pay (TOB-10).
- **Changed (refusals)**: hc's `not_found` failure on a task or agent-session verb
  is a plain one-line refusal naming the target and `tob agents --all`, never the raw
  hc JSON blob; `agents --json` refuses plainly on an encode failure instead of
  printing `{}`; a session-level wait on an idle terminal answers at once with
  `.done`, as promised — the mapping keys hc's documented session-wait shape for
  an idle terminal (`ended: true` with `status: "idle"`); a terminal hc does not
  report in that shape keeps the honest unsettled answer, so the promise is
  stated for the documented shape and never weakened.
- **Added**: `hc run --rm` pass-through on the harness spawn options (the task
  family's `--rm`; the default keeps every existing launch byte-identical).
