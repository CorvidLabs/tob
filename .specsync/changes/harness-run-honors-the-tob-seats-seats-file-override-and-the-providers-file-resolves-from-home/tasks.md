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
- [ ] Record the definition approval, then the scoped review. Blocked: the
      interview and the change check refuse on the orphaned workflow-v2
      baseline cutoff, and no human approval has been recorded for this change.