---
change: xp-sources-1
module: core
---

# Deltas — core

## Added

### REQUIREMENT REQ-core-39

Tob SHALL write ledger rows itself at the moment it witnesses an event; the
four sources SHALL pay in the fixed binary values with one award per
(beneficiary, kind, work item): (1) a settled `tob agent <name> do quest <id>`
turn records a completion for that seat with the quest id as work item;
(2) quest/subquest done pays only when tob witnessed that seat's settled turn
on that quest (Leif's confirmed witnessed-turn rule) and a bare done records a
0-XP unwitnessed row plainly marked; (3) a review verdict pays the reviewer
seat only for witnessed settled review turns on work by a different seat, with
the turn-to-work mapping recorded in the row's work item; (4) CI results shell
out to the already-authenticated `gh` CLI (no new token, no secret printed) and
pay green runs with new tests, an unavailable gh being honest n/a. XP SHALL
stay display-only.

Acceptance Criteria:
- Each source pays exactly once per (beneficiary, kind, work item).
- A bare sub-done with no witnessed turn records 0 XP marked unwitnessed.
- A seat reviewing its own work earns nothing.
- gh unavailable or unauthenticated renders n/a, never an invented award.
- The panel and `tob ledger list` distinguish witnessed vs unwitnessed rows.
