# Lesson bundle: live-end-to-end-suite-one-command-drives-real-sessions-through-the-present-backend-cast-send-do-quest-poll-stop-status

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Live end-to-end suite: one command drives real sessions through the present backend (cast, send, do quest, poll, stop, status, ledger verify), touching only sessions it started, safe on the real machine; every later plan item extends it
- **Kind**: Feature
- **Specs**: core
- **Paths**: scripts/live-suite.sh, Tests/TobKitTests/LiveSuiteSmokeTests.swift
- **Acceptance**: ONE COMMAND (scripts/live-suite.sh) runs the whole suite and prints a pass/fail line per step; SAFE on the real machine: it derives unique run-tagged session names (tob-live-<runid>-*), creates its own disposable quest(s) and party file under TOB_QUESTS/TOB_PARTIES/TOB_CONFIG_HOME overrides pointing INSIDE a temp root so the user's real quests/parties/ledger are never touched; ledger writes go to the temp ledger; STEPS: (1) cast a party from a run-local tob.toml, (2) agent send to a seat and observe a settled done, (3) agent do quest on the disposable quest and see the settle, (4) advisor poll returns at least one honest verdict or honest timeout, (5) agent stop removes only its own run-tagged sessions (count-before/count-after naming them), (6) tob agent status renders the roster from the run config, (7) tob ledger verify passes on the temp ledger with the suite's own rows. Backend-agnostic: it uses whatever harness the run config names (herdr today; rune when it exists) so the same suite proves both backends. Non-zero exit on any step failure with the failing step named. A README section documents running it and reading it. The suite must pass once live on the real machine (Herdr + oMLX) as its acceptance evidence.

## Evidence

- Verification commit: `f6a5ef586233f9c8de7a22db4a321632253dc047`
- Base commit: `4d585ef8c50cb8f98f8f0f4d9a275f77ca34da3f`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Ucontext

(completed by the assigned worker)

## From the change's design.md

# Udesign

(completed by the assigned worker)

## From the change's testing.md

# Testing

## Live acceptance runs (real machine, real hc + oMLX backend)

| Run | Date (2026-11-28, UTC) | Result | Evidence |
|---|---|---|---|
| 1 | ~21:26 | FAIL send (stale CLI shapes in script: `tob agent party`, `tob hc ls --json`) — script bugs the suite caught | /tmp live-suite run1 output |
| 2–4 | ~21:35–22:30 | FAIL send/do-quest: deep worker/reviewer templates turn probes into work orders (flint implemented an unsolicited fix; qwen38 re-reviewed past 1200 s) — honest timeouts, no fake settles | runs 2–4 outputs |
| 5 | ~22:45 | 7/9 PASS (cast, send, do-quest, stop, status, ledger-verify; poll fail: 32-char hc name limit on 35-char spawn names) | /tmp/live-suite-run5.log |
| 6–7 | ~23:00–23:40 | FAIL send (model latency under server load); run 7 poll PASS with 2 real verdicts | /tmp/live-suite-run6/7.log |
| 8 | ~23:44 | **ALL 9 STEPS PASS, suite exit 0** with the tob-live-smoke template (one-line answers, no tools) on all three seats | /tmp/live-suite-run8.log |

Run 8 (final config) recorded output:

```
PASS cast
PASS send
PASS do-quest
PASS poll
council tob-live-1795914242: 2 verdict(s) from 2 advisor(s)
PASS stop
stop: tagged sessions before=3 after=0
PASS status
PASS ledger-verify
```

Suite exit: 0 (captured without a pipe). The do-quest step paid a witnessed
completion row in the run's TEMP ledger (seq 1, witnessed) and the roster
rendered `LIVE-...-LEAD Lv 0 · 40/100 xp` — the full XP loop (quest → settled
turn → witnessed row → panel) verified live.

## Fix iterations driven by the runs

- Script CLI shapes fixed to the post-merge interface (`tob council party`,
  `tob hc -- ls --json`, worker = the run's own lead seat).
- Exit-code propagation verified (trap exits 1 naming the first failing step).
- RUNID shortened to fit hc's 32-char spawn-name limit (`tob-live-<epoch>-*`).
- Stop step now stops all three run-spawned seats before the all-gone assert.
- Dedicated `tob-live-smoke` herdr template added (one-line answers, no tools);
  deep worker/reviewer templates are for real work, not harness smoke probes.

## Unit tests

351→352 tests, 0 failures on this branch (flint's parked old-receipt patch is
NOT on this branch — parked at /tmp/reviews/0001-*.patch as out-of-scope).

## Where these lessons go

- `specs/core/context.md`
