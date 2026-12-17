---
change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
artifact: research
---

# Research

What was investigated before and during the implementation:

- **The herdr surface.** The installed herdr's `hc` shapes were captured live
  (`hc ls --json`, `status`, `wait`, `read`, `kill`, `send`, `run --bg`,
  `attach`, `rm`) and are recorded in the test fixture's fake-hc; the verb
  behavior is defined against those shapes, not against guesses. `hc attach`
  is a PTY attachment and stays human-only (Leif, 2026-12-16).
- **The existing plumbing.** `Harness` trait, `AgentCommandHarness` (2615
  lines, the full arg shape), `RuneHarness` + the daemon seam (`status`/`ls`/
  `send`/`wait`/`read`/`kill` ops), `AgentsLive` (both sources, `maxLive`),
  the XP plumbing (`XpSources`, `usage:<verb>:<target>` keys), and
  `GitWriterGuard` internals (pid+boot records in a rendezvous dir,
  `liveHolders`, the self-retry exemption) were read in full before the first
  edit; the verbs ride the trait, so no new transport exists.
- **The gap.** The 2026-12-16 inventory (/tmp/q14-inventory/INVENTORY.md,
  q-14-1) sized the missing pieces: seat observation/control, the task
  family (largest), the addressed report channel, `agents --json`, XP hooks.
- **Leif's decisions (2026-12-16, session record):** `hc attach` human-only;
  trust dialogs/keys stay on `hc`; harness-run pays XP; family name `task`;
  `put`/`label`/`events`/`keep` deferred.
- **The review (REVIEW-q142.md, kept with the session record).** Eight
  findings on the first slice; each was traced to its root before fixing:
  F1 the `defer` at Task.swift:166 released the guard at spawn (the doc's
  parity claim was false — held session records chosen over dropping the
  claim); F2 the missing records (this change); F3 `task rm` unpaid while
  `agent rm` pays; F4 the session-level idle settle fell through to
  `.unobserved`; F5 raw hc JSON on `not_found`; F6 four files missing
  trailing newlines; F7 `agents --json` printed `{}` on an encode failure;
  F8 the named test gaps.
- **Spec landscape.** `specs/core/` owns the CLI surface; the highest
  existing requirement was REQ-core-62; the delta adds REQ-core-63/64 and
  modifies REQ-core-56/62 (original sentences preserved verbatim — checked
  mechanically). The core spec's `files:` list did not own
  GitWriterGuard.swift (a pre-existing gap the ready check surfaced);
  extended under the documented fix-19 precedent (REQ-image-9).
