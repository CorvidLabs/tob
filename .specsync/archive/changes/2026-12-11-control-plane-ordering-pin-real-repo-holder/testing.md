# Testing

- Full suite: 702 tests, 1 skipped, 0 failures; lint clean.
- Red-check recorded: with the cap block moved below `GitWriterGuard.claim`,
  the pin failed with the guard's "held by another live agent" refusal (the
  exact wrong-order shape); restored, the pin passes with the cap wording and
  only the seeded holder remains.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-62 | The ordering is now observable at the command level: red at guard-first (verified), green at cap-first; suite 702/1/0; lint clean. |
