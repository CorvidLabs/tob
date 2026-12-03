# Delta — core

Leif, 2026-11-30: "Why is astra and fable not really astra and fable." The
audit found the advisor seats carry no persona, no profile, and no council
memory — stock reviewer templates wearing name tags, reborn strangers every
round, with panels that honestly report "no recorded activity" for seats that
delivered five verdicts. Leif approved drafting this change ("Yes").

## Added

### REQUIREMENT REQ-core-45

Advisor characters SHALL be real characters: each advisor seat (astra, fable,
grok) SHALL have (a) a persona advisor template carrying its identity, review
philosophy and voice, used at every council round so the advisor knows who it
is; (b) a human-reviewed profile in the model-team format
(agents/<name>/profile.md, model-authored, Leif-approved); (c) a council
memory file that the convening prompt loads and the collected verdict
appends, so round N's prompt includes round N-1's verdict lines — capped at
the last N rounds with an honest rollup line; (d) a character panel whose log
line, XP and skills render from the advisor's real verdict rows in the ledger
— never "no recorded activity" for a seat with delivered verdicts. Persona
text SHALL be written by the model itself and human-reviewed by Leif before
adoption; memory files are readable and never the XP source of truth — the
witness chain stays the source of truth. XP SHALL stay display-only.

Acceptance Criteria:
- The advisor's own name and philosophy appear in the system prompt of every
  council round it is convened for.
- A two-round council: round 2's convening prompt contains round 1's verdict
  lines for that advisor.
- After a delivered verdict, the advisor's panel log line shows it and XP
  accrues from the real ledger row.
- Memory files cap at the last N rounds with an honest rollup line.
- Profiles carry the human_review field and land only after Leif's review.
