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

## Known blemishes in this change's records (documented, not fixable in place)

- **L5 (round-2 review): the send-back reason is the literal string "placeholder".** The
  approvals ledger is append-only, so the record cannot be rewritten. The send-back
  (2026-12-10 ~19:38 MST) was actually made for the round-1 review findings B1 (approval
  record cited a task brief, not Leif's own chat), B2 (alias scorecard rows dropped), B3
  (records drifted from the approved delta) and L1-L5 of that round. Any reader of
  `approvals.json` should read this section as the real reason.
- **L6 (round-2 review): the change id keeps the word "runescape"** (`leif-xp-runescape-curve-and-weighted-sources`,
  state id/slug/title). Change ids are immutable paths in SpecSync — renaming would break
  the ledger and the archive. The CONTRACT wording is `classic` everywhere (the delta, the
  living requirements, the code); Leif's rename instruction (his message 8447 in session
  01a250fe, 2026-12-11T01:18:41Z) is reflected in the contract, not the id.

- **glm53-reviewer finding 5 (info): the usage daily cap rules the appends per RAW actor
  name** (`recordUsageOnce` dedups/caps on the claim actor), while the panel's tob-use bar
  counts per RESOLVED seat — a character paying through both a legacy alias and its real
  seat could show n/cap-today above the cap in the bar. The ledger's appends stay honestly
  capped per raw name; the bar's row count is a view. Contrived; left as-is for this change.
