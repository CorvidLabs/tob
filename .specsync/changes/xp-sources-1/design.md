---
change: xp-sources-1
artifact: design
---

# Design

- EvidenceLedger gains tob-side record calls: recordCompletion(seat:workItem:
  claim:evidence:), recordUnwitnessed(seat:workItem:), recordReviewVerdict(
  reviewer:reviewedSeat:workItem:evidence:) — each appends under the flock with
  kind + fixed award values; the witness is tob/<version>.
- Witnessed-turn lookup: the durable session store records the settled turn per
  session; the ledger row's work_item (quest id) + actor (seat) is the join key.
- Review mapping: the poll's verdict record carries reviewer seat + the
  reviewed work item (the convening message names it); self-review (reviewer ==
  reviewed) records nothing.
- CI: `gh run list --repo <origin> --limit N --json ...` parsed leniently;
  no token configuration, no secret output; failures = n/a.
