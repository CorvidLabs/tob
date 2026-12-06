---
change: fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file
artifact: context
---

# Context

Leif wants rune as the default party backend, but only after a fair bench against
Herdr. The 2026-12-06 bench was one short probe on a throwaway seat: Herdr's
~34–39 tok/s came from a live status line, Rune's ~82 tok/s came from the model's
machine-wide generation counter, and another Qwen seat was on the GPU. Those
numbers do not compare anything.

Constraints already fixed by Leif (2026-12-06, typed):

- Same model, same task, same timeout; one seat at a time; nothing else
  generating on that model.
- A temporary seats file; the real `~/.config/tob/tob.toml` is never edited.
- Per-backend record: done or not, elapsed time, tok/s from that session itself,
  malformed tool calls.
- Rune tok/s may not come from oMLX's machine-wide counter. If the rune session
  has no per-session rate, fix the sampler before calling a winner.
- Run Herdr, stop it, then run Rune. Report and stop; the default switch is
  Leif's decision, made later, in chat.

Prior art: the party-conductor change (branch party-harness-driving, HEAD
1ef38e27) already made the conductor launch through the harness backend and gave
`tob party` a one-command backend switch. Rune sessions run pi in a local PTY;
`RuneHarness` lives in TobKit; `PartyDps` is the existing tok/s sampler that
today reads oMLX usage plus per-agent `hc` screen samples — i.e. it has no
per-session rune rate, which is exactly the gap this change closes before the
bench numbers mean anything.