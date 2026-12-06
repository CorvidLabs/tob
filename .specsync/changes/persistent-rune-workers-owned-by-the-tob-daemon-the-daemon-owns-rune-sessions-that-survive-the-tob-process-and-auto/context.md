---
change: persistent-rune-workers-owned-by-the-tob-daemon-the-daemon-owns-rune-sessions-that-survive-the-tob-process-and-auto
artifact: context
---

# Context

Piece 2 of the rune party flip (ticket B of six, agreed with Leif on
2026-12-06). The shipped bench change (REQ-core-53, archived) proved
session-owned rates are measurable for both backends (herdr 150.7 vs rune
147.6 tok/s, indicative only) and exposed two blockers the bench checker
verified in code: rune launches skip the seat template's body (herdr prepends
it; a rune seat runs without its persona), and rune sessions die with their
caller. Both must land before bench 2 (median of 3, identical delivered
prompts) and before any seat default flips.

Constraints from Leif's earlier decisions: Herdr Core stays first-class (hc
untouched); workers build code via rune-dispatched deepseek seats (dogfooding);
the daemon auto-starts on demand; no seat flip and no tob.toml edit in this
change; the party watch TUI is ticket C, separately scoped.