---
change: harness-run-honors-the-tob-seats-seats-file-override-and-the-providers-file-resolves-from-home
artifact: tasks
---

# Tasks

- [x] `SeatConfig.resolve` takes the seats-file override and passes it on.
- [x] `tob harness run` and `tob seat show` pass `TOB_SEATS` into resolution.
- [x] The providers file resolves from the config home, never from the
      seats-file override; the interim `TOB_PROVIDERS` read is dropped.
- [x] `tob onboard` writes `provider` and `runtime` on every seat of the
      template roster.
- [x] Test the resolve path: the override reaches the resolver, the providers
      file still comes from home, an unknown provider still refuses.
- [x] Amend REQ-core-25 in `deltas/core.md`.
- [x] Record the definition approval (Leif, pi chat 2026-12-06, recorded by
      t14z) after the workflow-v2 baseline cutoff was re-pointed at the
      rewritten lineage (c717cae); the interview and the change check run
      green on the repaired lineage.