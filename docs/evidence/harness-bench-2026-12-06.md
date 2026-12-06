# Harness bench — Herdr vs Rune (fair run)

Change: fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file
Date: 2026-12-06 · Tree: /Users/tob/Development/_tob at 1ef38e27 (+ change records, sampler and harness fixes)

## Method (fixed before either run)

- Same model: `omlx/Qwen4-35B-A3B-oQ6e-mtp` (template `qwen38-worker`, runtime `pi`).
- Same task text (read three fixed Swift files, count funcs/computed props,
  write `bench-result.md` ending `total: 5`), identical scratch dirs
  (identical file checksums), same timeout (420 s).
- One seat at a time from a temporary seats file (`TOB_SEATS`), Herdr first,
  stopped, then Rune. The real `~/.config/tob/tob.toml` was not touched
  (verified byte-identical; the bench seats files are
  `/tmp/tob-bench-2026-12-06/seats-{herdr,rune}.toml`).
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
  that session's own messages — session-owned, never the machine-wide counter.
  Implemented as `PiSessionUsageSampler` (Sources/TobKit/PiSessionUsage.swift),
  unit-tested (Tests/TobKitTests/PiSessionUsageTests.swift, 7 tests), and used
  for BOTH backends, so the two rows measure the same thing.
- Wall-clock elapsed and done/not-done are recorded separately from the rate.

## Harness fixes the bench forced before the runs were honest

1. **Herdr false timeout on the agent's report message.** `hc wait` ends with
   `ended:false, reason:"message"` when the seat delivers its final report; the
   old `HerdrHarness.outcome` mapped every `ended:false` to a timeout error. A
   shakedown herdr run that finished correctly (artifact written, hc reported
   done) was misreported `error: timed out waiting for turn 0` at 18 s. Fixed:
   `reason == "message"` is the turn's settle (done), with a fake-hc unit test
   (`HarnessFakeHcTests.testFakeHcWaitEndedByTheAgentMessageSettlesDone`).
2. **Rune false done on a booting runtime.** `RuneHarness` delivered the launch
   task into a freshly spawned agent runtime immediately; pi's TUI boot output
   went quiet one settle window (800 ms) and the launch settled `done` in 1.3 s
   before pi had processed anything — the child then died with the tob process
   and no work happened (no session file, no artifact). Fixed: for agent-runtime
   launches (template/runtime argv), the launch-task delivery now waits for
   boot quiet — output present and quiet one settle window — bounded at 30 s,
   then delivers the task. Shell-command launches are unchanged. Real-PTY test:
   `RuneHarnessTests.testRealPtyAgentRuntimeLaunchWaitsForBootQuietBeforeDeliveringTheTask`.

## Results (the clean runs)

| Backend | Done | Elapsed wall (command) | Session gen tok/s | Malformed tool calls |
|---|---|---|---|---|
| herdr | yes (`t1r3 done`; artifact correct, `total: 5`) | 22.4 s | 205.0 | none |
| rune | yes (`qwen38-worker done`; artifact correct, `total: 5`) | 39.2 s | 147.6 | none |

- Rate provenance for both rows: that run's own pi session JSONL
  (`~/.pi/agent/sessions/--private-tmp-tob-bench-2026-12-06-run-<backend>--/…jsonl`) —
  never the oMLX machine-wide counter.
  - herdr: 8 assistant messages, 4409 generated tokens (output+reasoning),
    21.5 s of message generation time → 205.0 tok/s.
  - rune: 3 assistant messages, 1009 generated tokens, 6.8 s generation time →
    147.6 tok/s.
- Wall vs rate: the rune row's extra wall time is boot + boot-quiet + typing +
  settle overhead (session first→last assistant message: herdr 20.3 s, rune
  5.6 s), not generation speed.
- Variance caveat: run-to-run rates on this model swing widely (an earlier
  herdr shakedown run of the identical task measured 92.7 tok/s; the rune
  shakedown could not complete at all before fix 2). One clean run per backend
  is what the protocol asked for; treat the two rates as indicative, not
  precise — the honest headline is that both backends completed the identical
  task with no malformed tool calls, and per-session rates are now measurable
  for both.

## Run log (real commands and outputs)

- Herdr launch attempt 1: refused `name_taken` (a stale finished `qwen38-worker`
  terminal, t1qx, held the name) — killed the stale terminal, no bench data.
- Herdr shakedown run (before fix 1): command returned
  `harness run: t1r2 error: timed out waiting for turn 0` at 18.1 s while the
  seat actually finished (bench-result.md written; the final report message
  arrived from t1r2 immediately after). Session record: 8 messages, 2729
  tokens, 29.4 s gen → 92.7 tok/s. Superseded by the clean run after fix 1.
- Herdr clean run: `t1r3 done`, start 1796594049507 → end 1796594073369
  (22.4 s). Seat stopped: `tob hc kill t1r3` → `finished killed`; `hc ls`
  shows no bench terminal.
- Rune shakedown run (before fix 2): `qwen38-worker done` in 1.3 s — the false
  boot settle described above; no artifact, no session file. Superseded.
- Rune clean run (after fix 2): `qwen38-worker done`, start 1796594882440 →
  end 1796594921162 (39.2 s). The process-local session ended with the command
  (rune teardown at exit); no live pi process on the run-rune cwd afterwards;
  the session's JSONL record persists and is the rate source.

## Verdict

Both backends completed the identical task honestly and are now measurable per
session. The switch decision is Leif's; this report stops here and does not
change any real seat.