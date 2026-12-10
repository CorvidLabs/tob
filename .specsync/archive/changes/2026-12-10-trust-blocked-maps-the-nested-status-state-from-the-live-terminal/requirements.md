---
change: trust-blocked-maps-the-nested-status-state-from-the-live-terminal
artifact: requirements
---

# Requirements

### REQ-core-54 — trust-blocked maps either shape

Full amended text in deltas/core.md (built from the current canonical
block): the blocked mapping keys off the top-level state OR the nested
status.state, so the live capture settles .blocked (exit 9); a refusal with
no blocked shape anywhere stays an error.

Acceptance Criteria:

- The live capture shape (state live + status.state blocked + sent:false)
  settles .blocked — pinned by a test replaying the exact captured JSON.
- A refusal with a working status and no blocked shape stays .error — pinned.
