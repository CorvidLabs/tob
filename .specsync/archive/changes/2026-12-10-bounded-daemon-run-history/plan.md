---
change: bounded-daemon-run-history
artifact: plan
---

# Plan

## Approach

Add `history: [DaemonRunRecord]` to `DaemonState` with `historyCap = 50` and a
`record(_:)` mutator that appends and trims from the front, so the cap lives in
one place. Give `DaemonRunRecord` an optional `job` — the history is one flat
list, so a record has to name its job; the field is optional and synthesized
decoding treats it as absent, which keeps `lastOutcomes` (where the key already
names the job) and pre-existing state files readable. Decode `history` with
`decodeIfPresent … ?? []`, the same rule #114 used for `running`. Append in
`DaemonRunner.runOnce` right where `lastOutcomes` is written, after every job and
before the save, so a crash mid-run keeps the finished jobs. Render the five
newest records in `DaemonCore.statusTable` as a `recent runs` section.

## Out of scope

- The dashboard history panel (q-10 (d) / quest q-9): it reads this state.
- Recording an interrupted marker as a history record: an interrupted run never
  ran, so it gets the existing `interrupted` log line and nothing in the history.
- Changing the scheduler, the lock, the log line format, or `REQ-daemon-6`.
- Retiring or pruning old state files.

## Steps

1. Fresh clone of main (`6d493fc`), branch `daemon-run-history`.
2. Tests first: append order and per-run outcomes, the cap, lenient decode of a
   pre-history state file, the round trip, and the status-table section.
3. `DaemonRunRecord.job`, `DaemonState.history` + `historyCap` + `record(_:)`,
   lenient decode.
4. Append in `runOnce`; render in `statusTable`.
5. Strengthen the #114 stale-marker pin so it also asserts the interrupted run
   records no history and no last run.
6. Full suite, lint, the real `tob daemon status`, records, commit (no push).

## Risks

- The state file grows to 50 records (a few KB); it is rewritten atomically after
  every job, so a larger file costs a slightly bigger write. Bounded, so no
  unbounded growth.
- The status table gains lines below the job table; anything parsing it by line
  count would notice. Nothing in the repository does, and the section is only
  present once a history exists.
- `DaemonRunRecord` gains a field, and it is also the value type of
  `lastOutcomes`; the field is optional so old records and old files decode.

## Constraints consulted

- REQ-daemon-5 (catch-up, real finish times, slots, in-flight visibility) and its
  #114 clarifications.
- REQ-daemon-6 (no secrets in state or logs): the history carries job name, time,
  outcome and slot — never task text or cwd.
- TOB-6 (nothing fails silently): the lenient decode and the `interrupted` line.
- The #114 lenient-decode pattern for `running`, followed exactly.
