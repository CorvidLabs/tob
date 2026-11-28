---
id: xp-sources-1
state: verifying
type: feature
base_commit: ba8b0abf43a23afa08869186555f62a5cc23de6a
---

# Xp-sources-1

## Intent

xp-sources-1

## Affected Canonical Specs

- `core`
- `quest`

## Acceptance Criteria

- Tob writes ledger rows itself at the moment it witnesses an event (no human/agent-invoked add): SOURCE 1 settled agent turns — when tob agent <name> do quest <id> ends in a settled done, tob records a completion row for that seat and that quest (work_item = the quest id); SOURCE 2 quest/subquest done — Leif's confirmed witnessed-turn rule: a completion pays only when tob witnessed that seat's settled turn on that quest; a bare tob quest sub-done with no witnessed turn records a 0-XP unwitnessed row (kind completion, value 0, plainly marked unwitnessed in panel + list); SOURCE 3 review verdicts — tob pays the reviewer seat when it witnessed a settled review turn on work by a DIFFERENT seat (the poll/record says which turn reviewed what: the review turn's work_item names the reviewed seat + artifact); a seat reviewing its own work earns nothing; SOURCE 4 CI results — tob shells out to the ALREADY-AUTHENTICATED gh CLI (gh run list / gh api checks, no new token, no secret printed) to read green check runs for the repo head; tests added and green pay the authoring seat; if gh is unavailable or unauthenticated the source is honestly n/a, never invented. XP stays display-only; one award per (beneficiary, kind, work item); a stat with no evidence prints n/a; award sizes stay fixed in the binary. The unwitnessed-0-XP rows and witnessed rows are distinguishable in tob ledger list and the panel.

## No-spec Rationale

Not applicable
