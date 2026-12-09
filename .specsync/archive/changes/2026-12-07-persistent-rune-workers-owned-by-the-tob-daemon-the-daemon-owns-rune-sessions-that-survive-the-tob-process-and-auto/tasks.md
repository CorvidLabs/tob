---
change: persistent-rune-workers-owned-by-the-tob-daemon-the-daemon-owns-rune-sessions-that-survive-the-tob-process-and-auto
artifact: tasks
---

# Tasks

- [x] T1: Template-body delivery on rune launch — load the seat template body
  (installed templates home first, repo mirror fallback) and deliver it as the
  agent's first message before the task; pin with a fake-runtime test that
  captures stdin and asserts body-then-task ordering.
- [x] T2: Daemon-owned persistent rune sessions — spawn/read/status/stop over
  the daemon-rune socket with the daemon holding the RuneSession; lifecycle
  tests with a fake runtime: spawn, caller exit, status still live, stop.
- [x] T3: Idempotent daemon auto-start — commands that need the daemon start it
  transparently; start-twice is a no-op with exit 0; test both.
- [x] T4: Unified `tob agent status` party view — one row per live seat across
  herdr and rune: name, backend, state, tok/s (PiSessionUsageSampler; missing
  marker when no rate yet); aggregation tests with fake backends.
- [x] T5: Update specs (REQ-core-54), docs, and the change's testing.md; full
  suite green; no edits to the real tob.toml.