---
change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
artifact: testing
---

# Testing

# Testing

Red-first unit tests with a fake harness (kill/spawn order, reap-failure path, clean path); then swift test full suite.
# Testing

Red-first: testRunnerReapsAStillLiveSessionUnderTheSpawnNameBeforeSpawning and
testRunnerSettlesSlotErrorWhenTheReapFailsAndStillSpawnsNot failed against the
unmodified runner (no reap happened; the collision would have reproduced). Green after
the reap in runJob. testRunnerSpawnsDirectlyWhenNoSessionHoldsTheSpawnName guards the
negative (a different-name live session is never touched). Full suite: 854 tests,
0 failures, 1 skipped.
