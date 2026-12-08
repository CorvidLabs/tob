---
change: retire-the-astra-and-fable-advisor-seats-req-core-45-names-the-active-advisor-seats-instead-of-the-fixed-trio-astra-gpt
module: core
---

# Delta — core

## Added

None.

## Modified

### REQUIREMENT REQ-core-45
Advisor characters SHALL be real characters: each active advisor seat SHALL
have (a) a persona advisor template carrying its identity, review philosophy
and voice, used at every council round so the advisor knows who it is; (b) a
human-reviewed profile in the model-team format (agents/<name>/profile.md,
model-authored, Leif-approved); (c) a council memory file that the convening
prompt loads and the collected verdict appends, so round N's prompt includes
round N-1's verdict lines — capped at the last N rounds with an honest rollup
line; (d) a character panel whose log line, XP and skills render from the
advisor's real verdict rows in the ledger — never "no recorded activity" for a
seat with delivered verdicts. Persona text SHALL be written by the model
itself and human-reviewed by Leif before adoption; memory files are readable
and never the XP source of truth — the ledger's witnessed verdict rows are.
The active advisor seats as of 2026-12-04 are the local seats plus grok
(xAI subscription): astra (GPT) and fable (Claude) are RETIRED as of
2026-12-04 per Leif's decision — their cloud auth was not ready and the
council runs local + grok; their agents/<name>/ rows stay as history marked
retired. Persona text SHALL still be model-written and Leif-reviewed before
adoption.

#### Acceptance Criteria

- REQ-core-45's text no longer hardcodes the astra/fable/grok trio; it names
  the active seats and marks astra/fable retired 2026-12-04.
- agents/INDEX.md carries a retired note on the astra/fable rows.
- grok-advisor.md prose assumes the other seats are "the local seats", not two
  named members.
- specsync check passes; PR #79 merges with this change archived.

## Removed

None.
