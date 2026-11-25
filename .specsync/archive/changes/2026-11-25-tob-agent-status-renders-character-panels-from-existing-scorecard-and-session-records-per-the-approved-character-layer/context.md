---
change: tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer
artifact: context
---

# Context

Quest q-18, the first implementation slice of the approved character layer:
`docs/DESIGN-character-layer.md` (Leif's design gate 2026-11-24, "I approve",
pi chat; council delta rounds 1–9 baked in; origin quest q-10 / tob issue 33).
The command is `tob agent status` — the character panel of design §5. The one
rule it implements: every stat is computed from evidence, nothing is hand-set
(design §1); a missing piece of evidence renders `unknown`, never an invented
number.

v0 computes **read-only from existing data only**:

- the scorecard evidence at `~/Development/_tob/docs/evidence/flint-scores.jsonl`
  (the 9 real Flint rows, 2026-11-20/21, identical to the committed extract
  `docs/evidence/flint-scores.jsonl`) — the evidence behind the design
  appendix's worked example, which is the acceptance reference: Flint at
  level 0, 85 XP (1 completion × 40 + 3 review verdicts × 15), skills
  code 4 / review 2 / process 4 / writing 2 (capped, n=2);
- the tob quest store (`TOB_QUESTS`, default `~/.tob/quests`) for the party
  line: a party is a quest with 2+ assigned workers (design §5).

Out of v0 by design: the evidence ledger (design §6 — it does not exist yet),
writes to `~/.local/share/tob/characters/` (the separate `tob agent update`
writer), `--explain`, design/confirmation/test-green/bug-found/rook awards and
the −100 gate-violation row (they need ledger/gate records), live harness
state, and guilds. The panel works offline (design §5): character history is
independent of any running harness.

Constraints: TOB-1 (readable at a glance), TOB-2 (stable non-interactive
output, never an interactive prompt), TOB-6 (plain non-zero failures),
TOB-7 (Swift first), TOB-8 (one command per job; `--json` allowed for
agents), TOB-9 (tests exercise the real path — the real computation over the
real scorecard file). Never print a secret (TOB-4): the scorecard's
`evidence` field is a redaction note, and no key material is read.
