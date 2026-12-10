---
change: daemon-records-real-run-times-slots-and-in-flight-state
artifact: requirements
---

# Requirements

### REQ-daemon-5 — real run times, slots, in-flight visibility

Full amended text in deltas/daemon.md (built from the current canonical
block).

Acceptance Criteria:

- Two jobs in one tick record distinct finish times 28 minutes apart.
- A catch-up whose recorded slot is today's does not double-fire.
- An in-flight job renders "running since <time>", never "never".
