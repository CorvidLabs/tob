---
change: live-end-to-end-suite-one-command-drives-real-sessions-through-the-present-backend-cast-send-do-quest-poll-stop-status
artifact: testing
---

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