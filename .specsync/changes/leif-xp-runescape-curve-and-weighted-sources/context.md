---
change: leif-xp-runescape-curve-and-weighted-sources
artifact: context
---

# Context

Leif asked (Cursor chat, 2026-12-10, quoted verbatim): "I want the XP to be a mixture of requests, tokens per second, and confidence of the change, and also using Tob itself. I want to be able to add and tweak all of that. The XP is a little too strict. Make the levels like RuneScape levels, with a big curve. The agents that are working hard should level up."

Constraints a session picking this up needs:
- XP stays display-only (REQ-core-38); a level never changes what a command does; casting never reads character state.
- The usage-XP gate (TOB-10, REQ-core-41) is unchanged: `--as`/`TOB_AS`, parse-derived work items, dedup, honest capped rows. Only the award size and daily cap move to config.
- Award sizes for completion/review stay binary defaults; the confidence multiplier scales them (full confidence = today's 40/15).
- History is never repriced: an event without a recorded confidence keeps the full award; the flint extract keeps level 0 / 85 XP at `curve: sqrt`.
- `docs/evidence/*.jsonl` and the ledger are read through the `[names]` map, never rewritten.
- The v0.6.0 seats file is `tob.toml`; the xp weights file is a separate `xp.toml` in the same config home.

Ruled out: putting the weights in `tob.toml` (mixes roster with economy), deriving confidence automatically from CI/review in this slice (the ledger cannot see tests-green/on-main yet — recorded confidence comes from the appender), and repricing legacy ledger rows.
