---
change: persistent-rune-workers-owned-by-the-tob-daemon-the-daemon-owns-rune-sessions-that-survive-the-tob-process-and-auto
artifact: testing
---

# Testing

Planned verification:
- Fake-runtime rune-launch test asserting the template body is delivered as the
  first message, task second (T1).
- Daemon lifecycle tests with a fake runtime: spawn, caller exit, status still
  live, stop (T2).
- Daemon auto-start idempotence: start-twice no-op exit 0 (T3).
- Unified status aggregation tests with fake backends, missing-rate marker (T4).
- Full `swift test` suite green at the change tip; real tob.toml md5 unchanged.
