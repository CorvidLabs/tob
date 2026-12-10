---
change: agent-status-with-an-unknown-seat-name-refuses-and-lists-the-known-seats
artifact: change
---

# Change

`tob agent <name> status` refuses with exit 1 when <name> is neither a verb
nor a known seat, naming the unknown seat and listing the known seats. The
on-disk edits are this change's implementation; no open ends.
