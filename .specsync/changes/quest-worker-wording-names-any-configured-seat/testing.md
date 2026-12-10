---
change: quest-worker-wording-names-any-configured-seat
artifact: testing
---

# Testing

- WordingDriftTests gains a pin: the REQ-core-18 worker clause and the
  shipped quest help name the same seat vocabulary; "flint" appears in
  neither.
- Full swift test suite green; lint clean.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-18 | In-tree at this branch head (4fe3837b3874a7dfcff45742eab61949887192a8): the pin passes against the amended clause. |

## Verification evidence (recorded 2026-12-10)

- Command: `swift test` (full suite, unfiltered).
- Raw summary line: Executed 605 tests, with 1 test skipped and 0 failures (0 unexpected) in 98.657 (98.703) seconds
- Exit code: 0
- Commit SHA at recording: 4fe3837b3874a7dfcff45742eab61949887192a8
- Lint: clean for touched files (main's pre-existing EvidenceLedger flag is fixed on PR #112).
