---
change: bounded-daemon-run-history
artifact: docs
---

# Docs

- `changelog.d/2026-12-10-daemon-run-history.md`: new entry — the bounded history,
  the lenient decode, the `recent runs` section and the strengthened
  stale-marker pin.
- `specs/daemon/requirements.md` REQ-daemon-5 is re-stated in this change's delta
  with the three new acceptance criteria; the spec file itself lands on ship.
- `specs/daemon/daemon.spec.md:26` already lists `tob daemon status` tables and
  `daemon-state.json` as the module's surfaces, so no surface list changes.
- No design doc pins the status table's line count, so nothing else drifts.
