---
change: fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file
artifact: tasks
---

# Tasks

- [x] T1 — Determine whether a rune session exposes a per-session token rate.
      It does not (RuneSession tracks bytes, not tokens; the only tok/s was
      PartyDps's oMLX machine-wide fill). Fixed: `PiSessionUsageSampler` reads
      the driven pi session's own JSONL (usage.output + reasoning over
      durationMs); 7 unit tests. The same sampler serves both backends.
- [x] T2 — Temporary seats files authored (`/tmp/tob-bench-2026-12-06/seats-{herdr,rune}.toml`,
      one seat `bench-seat`, template qwen38-worker, model omlx/Qwen4-35B-A3B-oQ6e-mtp);
      identical task and scratch dirs (identical checksums); quiet check before
      each launch; the real tob.toml untouched (md5 e2ae4b3e2db5f0f852e3b78be945b294).
- [x] T3 — Herdr run: done (`t1r3 done`), 23.9 s command wall (turn's last message at +34.5 s — see the report's wall caveat), 150.7 tok/s complete-record rate,
      no malformed tool calls; seat stopped (`tob hc kill t1r3`), verified gone.
      Two harness fixes were forced first (herdr message-settle false timeout;
      see the report).
- [x] T4 — Rune run: done (`qwen38-worker done`), 38.7 s wall (including the dead boot wait finding 1 later removed), 147.6 tok/s
      session rate, no malformed tool calls. Required the rune boot-quiet fix
      (the first attempt was a false done at 1.3 s with no work done).
- [x] T5 — Report written: docs/evidence/harness-bench-2026-12-06.md (both rows,
      provenance, run log, variance caveat). `swift test` 579 green (1 skipped, re-run at HEAD);
      the switch decision is left to Leif.