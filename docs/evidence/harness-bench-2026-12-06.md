# Harness bench — Herdr vs Rune (fair run)

Change: fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file
Date: 2026-12-06 · Tree: /Users/example/Development/_tob, branch party-harness-driving, base e345ee08 → bench commit 8ab06a2e (+ review rework)

## Method (fixed before either run)

- Same model: `omlx/Qwen4-35B-A3B-oQ6e-mtp` (template `qwen38-worker`, runtime `pi`).
- Same task text (read three fixed Swift files, count funcs/computed props,
  write `bench-result.md` ending `total: 5`), identical scratch dirs
  (identical file checksums), same timeout (420 s).
- One seat at a time from a temporary seats file (`TOB_SEATS`), Herdr first,
  stopped, then Rune. The real `~/.config/tob/tob.toml` was not touched
  (md5 e2ae4b3e2db5f0f852e3b78be945b294 before and after; the bench seats
  files, task text, markers, run dirs and this run's own pi session records
  are committed under `docs/evidence/harness-bench-2026-12-06-runs/`).
- Driver, identical for both:
  `TOB_SEATS=<temp> tob harness run bench-seat "<task>" --cwd <scratch> --timeout 420`.
- Quiet check before each launch: no other pi session had produced tokens in
  the previous 5 minutes except this chat's own (this chat is blocked, not
  generating, for the whole synchronous run). The one active foreign seat
  (`_coms`, on Qwen4-35B) was waited out to ≥120 s of quiet before the Herdr
  launch.

## Sampler provenance (T1 finding, fixed before the runs)

- The rune session (`RuneSession` in Packages/RuneCore) has NO per-session token
  rate: it tracks transcript bytes, `startedAt`, `lastOutputAt` — no tokens, no
  rate. The only tok/s in tob before this change was `PartyDps`/`fillUnknownTps`,
  which reads the oMLX machine-wide per-model usage — the forbidden source.
- Fix: the driven agent (pi) writes each session's own record to
  `~/.pi/agent/sessions/<cwd-slug>/<ts>_<uuid>.jsonl`, and every assistant
  message carries `usage.output`, `usage.reasoning` and `durationMs`. The
  per-session generation rate is sum(output+reasoning) / sum(durationMs) over
  ALL of that session's assistant messages — session-owned, never the
  machine-wide counter.
- Scope note (qwen4 review, finding 4): `PiSessionUsageSampler`
  (Sources/TobKit/PiSessionUsage.swift, 7 unit tests on the real JSONL shape)
  ships in this change as the measured, tested rate definition; its production
  tob-surface call site is the unified `tob agent status` view in the NEXT
  change (piece 2, persistence + unified status). The numbers below are the
  sampler's computation run over each run's complete record.

## Harness fixes the bench forced before the runs were honest

1. **Herdr false timeout on the agent's report message.** `hc wait` ends with
   `ended:false, reason:"message"` when the seat delivers its report; the old
   `HerdrHarness.outcome` mapped every `ended:false` to a timeout error. Fixed
   with status-aware mapping after the qwen4 review: `status:"done"` (or no
   status field) is the settle; a message while still working is an
   interruption — `.unobserved`, and never persisted (a later wait re-asks hc).
   Tests: `testFakeHcWaitEndedByTheAgentMessageSettlesDone`,
   `testFakeHcWaitMessageWhileStillWorkingIsNotAPersistedDone`.
2. **Rune false done on a booting runtime.** `RuneHarness` delivered the launch
   task into a freshly spawned agent runtime immediately; pi's TUI boot output
   went quiet one settle window (800 ms) and the launch settled `done` in 1.3 s
   before pi had processed anything. Fixed: agent-runtime launches wait for
   boot quiet before delivering the task. The qwen4 review then caught that the
   first version of that wait could never see quiet (nothing pumped the PTY
   between `start()` and `send()`, so every launch burned the full 30 s bound —
   the proof was the new test passing in 31.6 s for a ~3 s boot). Final fix:
   `RuneSession.pump()` reads the PTY during the wait, boot quiet is detected
   in ~3.5 s (pinned by an elapsed assertion < 15 s), and the bound is budgeted
   against the caller's wait timeout, never added to it. Shell-command
   launches are unchanged.

## Results (the clean runs, rates recomputed over each complete record)

| Backend | Done | Wall (see caveat) | Session gen tok/s | Errored tool results |
|---|---|---|---|---|
| herdr | yes (`t1r3 done`; artifact correct, `total: 5`) | 23.9 s | **150.7** (4856 tokens / 32.2 s gen, 9 messages) | 1 (a failing `grep` the agent retried — not a malformed call) |
| rune | yes (`qwen38-worker done`; artifact correct, `total: 5`) | 38.7 s | **147.6** (1009 tokens / 6.8 s gen, 3 messages) | 0 |

- Rate provenance for both rows: that run's own pi session JSONL, committed at
  `docs/evidence/harness-bench-2026-12-06-runs/session-records/{herdr,rune}.jsonl` —
  never the oMLX machine-wide counter.
- **Correction (qwen4 review, finding 3):** the originally reported herdr
  205.0 tok/s was sampled before the run's final report message had flushed;
  over the complete record the rate is 150.7. Corrected, the bench is a
  **near tie — 150.7 vs 147.6** — not a 39% herdr edge.
- **Wall caveat (qwen4 review, finding 1):** the rune wall figure includes
  ~30 s of dead boot wait (the first boot-quiet version could not detect quiet
  and always burned its bound). Post-fix, rune's launch overhead is ~3.5 s of
  boot quiet; bench 2 (median of 3 per backend) will measure the fixed path.
- **Delivery caveat (qwen38-checker, B2):** the two backends did not receive
  the same delivered prompt. Herdr's launch goes through the Herdr template
  dispatch, which prepends the qwen38-worker body (house rules, report-back
  instructions — a 4,482-char envelope around the identical task text); the
  rune launch resolved only the template's command line and typed the bare
  463-char task, so the rune seat ran WITHOUT its template persona. The task
  body was identical; the delivered prompt was not, and herdr's extra tokens
  include work the envelope asked for (verification greps, a report-back
  message). This is a real rune-harness gap — template-body delivery on rune —
  and it is ticket B's scope; bench 2 will drive both backends with the same
  delivered prompt and only then are the rows comparable.
- **Wall measurement caveat (qwen38-checker, B3):** herdr's 23.9 s is command
  wall, but the wait settled ~10.6 s before that session's last assistant
  message (34.5 s) via the message-ended mapping this change later made
  status-aware; rune's 38.7 s covers its true settle. The wall columns are not
  measured the same way; the session-rate columns are the comparable numbers,
  and even those carry the B2 envelope skew (herdr's extra envelope work).
  Bench 2 measures both walls to true settle.
- Variance caveat: run-to-run rates on this model swing widely (an earlier
  herdr shakedown run of the identical task measured 92.7 tok/s mid-flight).
  Treat the two rates as indicative; bench 2's medians are the decision
  numbers.

## Run log (real commands and outputs)

- Herdr launch attempt 1: refused `name_taken` (a stale finished `qwen38-worker`
  terminal, t1qx, held the name) — killed the stale terminal, no bench data.
- Herdr shakedown run (before fix 1): command returned
  `harness run: t1r2 error: timed out waiting for turn 0` at 18.1 s while the
  seat actually finished (bench-result.md written; the final report message
  arrived from t1r2 immediately after). Superseded by the clean run after fix 1.
- Herdr clean run: `t1r3 done`, start 1796594049507 → end 1796594073369
  (23.9 s wall). Seat stopped: `tob hc kill t1r3` → `finished killed`; `hc ls`
  shows no bench terminal.
- Rune shakedown run (before fix 2): `qwen38-worker done` in 1.3 s — the false
  boot settle described above; no artifact, no session file. Superseded.
- Rune clean run (after fix 2, pre-review fix): `qwen38-worker done`, start
  1796594882440 → end 1796594921162 (38.7 s wall, including the dead boot wait
  finding 1 later removed). The process-local session ended with the command
  (rune teardown at exit); no live pi process on the run-rune cwd afterwards;
  the session's JSONL record persists and is the rate source.

## Review round (qwen4, dispatched through a rune seat, 2026-12-06)

`chough cases check` exit 0; `specsync check --strict` exit 1 on 69
pre-existing warnings (none in files this change touches; plain
`specsync check` exits 0); verdict REQUEST CHANGES with findings 1–4 above.
Rework: all four addressed in this revision — boot wait pumps the PTY (pinned
by the elapsed assertion), herdr message mapping is status-aware and never
persists an unobserved answer, the report's herdr rate corrected to the
complete-record value, and the sampler's call-site scope recorded above (plus
minors: `agentRuntimeSessions` cleared on kill, boot bound budgeted against
the caller timeout, wall arithmetic corrected, trailing newlines). The second
reviewer (glm53) and the ship gate follow this revision.

## Verdict

Both backends completed the identical task body; corrected session rates are
a near tie (150.7 vs 147.6) but the delivered prompts differed (checker B2)
and the walls are not same-measured (B3), so this bench is indicative only —
bench 2, on the fixed harness with identical delivered prompts, is the
decision bench. The switch decision is Leif's, on bench 2's medians after pieces 2–3
ship. This report does not change any real seat.

## Checker round 2 notes

- Template resolution nit (for bench 2): the herdr envelope came from the
  INSTALLED template (`~/.config/herdr-core/templates/qwen38-worker.md`,
  4,326 chars), not the repo mirror `herdr-templates/qwen38-worker.md`
  (3,787 chars) — the mirror is stale; bench 2 will name the resolved
  templates home.
- The scope declaration (affected_paths) never named the real product paths;
  renewing it with real paths is Leif's decision, folded into the ship gate.
