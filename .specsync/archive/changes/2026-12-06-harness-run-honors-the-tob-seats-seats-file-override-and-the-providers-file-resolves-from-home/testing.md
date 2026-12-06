---
change: harness-run-honors-the-tob-seats-seats-file-override-and-the-providers-file-resolves-from-home
artifact: testing
---

# Testing

Everything below ran in a `seat-env-fix` worktree of the tob checkout at
commit d82430a, on 2026-12-05.

- `swift test` — **524 tests, 1 test skipped, 0 failures** in 96.2 s. The skip
  is `OnboardLiveTests.testLiveOnboardFlowAgainstTheLiveServerIsGreenAndUnderBudget`,
  which skips itself when the local `hc` seat is blocked on its permission
  dialog. Two earlier full runs on this branch, before the new test existed,
  were 521/1/0.
- `fledge run lint` — exit 0, clean: every file under 800 lines, every
  function at complexity 15 or under.
- `specsync check --spec core` — exit 0. 1 spec checked, 1 passed, 9 warnings,
  0 failed. File coverage 42/47 (89%), LOC coverage 13407/16227 (82%).
- New test `HarnessRealPathTests.testSeatResolveTakesTheSeatsFileOverrideNotTheProvidersPath`
  resolves a seat through a `TOB_SEATS`-pointed roster whose file holds no
  `[providers.*]` table, with the providers file only in the config home, then
  asserts an undeclared provider still refuses. On the pre-fix line
  (`providers(inHome: home, env: env)`) it fails with
  `unknown provider: omlx (no [providers/omlx] entry in the providers config)`;
  with the fix it passes. The old input still passes:
  `testSeatResolveIgnoresEnvironmentOverrides` is unchanged and green.

Not run, and not claimed:

- The live rune-backend drive (a rune-bound seat completing a task through
  oMLX, exit 0, honest refusals exit 1). That evidence belongs to the earlier
  worker's report; nothing in this session re-ran it, so it is not recorded
  here as verified.
- `specsync change check --commit`, and the interview. Both refuse with
  "workflow-v2 baseline cutoff must be an ancestor of its introduction's first
  parent": `.specsync/workflow-v2-baseline.json` names cutoff commit a52659e,
  which the 2026-12-05 history rewrite orphaned. `specsync doctor` reports the
  finding but its suggested fix (restore the record from Git, or remove the
  stray directory) does not apply.