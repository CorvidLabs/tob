# Context — agent-safety-1

External review (Fable, fable-party.md, not-ready) of #57/main@1cb4c45. Leif's brief
2026-11-28: fix forward, nothing reverts. Commands agent send/stop/do/party + ledger
are FROZEN on the real machine until blockers close (fake-hc tests; supervised runs
only where the brief asks).

## LIVE evidence gathered 2026-11-28 (pre-fix, supervised)

1. `tob agent party main-five "…" → "council main-five: 0 verdict(s) from 2 advisor(s)"` +
   "timed out …: astra, fable" — **EXIT 0**. Review RIGHT: wait never contacts hc, the
   shared deadline bounds nothing, launch handles return at once, every advisor shows
   timed out. Failure also exits 0.
2. `tob agent send flint "…"` → `Error: harness: hc exited 5: t1cb is still starting`
   — **EXIT 0**. Review RIGHT: launch-handle consumption is a no-op, the send collided
   with the starting session. (Session t1cb did settle and ACK.)
3. `HOME=/tmp/empty-home tob agent status` → still renders the real roster and the real
   ledger path `/Users/tob/.local/share/tob/ledger (9 rows)` — home resolution ignores
   $HOME. Review RIGHT and worse than claimed (ledger path affected too).

## Standing constraints
- XP display-only (review confirmed intact); add a test that fails if casting reads
  character state.
- One award per (beneficiary, kind, work item).
- STOP-AND-ASK before: building the subquest-done rule (Leif has NOT confirmed the
  witnessed-turn rule), changing award values, independence enforcement, re-recording
  the approval, giving tob GitHub access for CI evidence, unsupervised real runs.
- party-cast-1's approval citation is annotated (conditional merge instruction applied
  17s after a send-back), not erased; the definition goes to Leif with his own words
  after the fixes.
