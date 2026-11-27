---
change: tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing
artifact: testing
---

# Testing

New tests in `Tests/TobKitTests/TobCommandTests.swift`, all driving the real
`Doctor` command handler via `parseAsRoot` / the injected init (fake
objects, no mock servers):

1. `testDoctorMissingRootExitsOneBeforeRunningChildren`:
   `Doctor.parseAsRoot(["-r", "<temp>/no-such-root"])` + `run()` →
   `ExitCode(1)`; captured output contains the plain missing-root line.
   Fails before the change (exit 0 today).
2. `testDoctorUnavailableBinariesExitOneWithFailureLines`: injected
   `ChoughClient(executable: "<missing>/chough", …)` and
   `SpecSyncClient(executable: "<missing>/specsync", …)` with an existing
   temp root → `ExitCode(1)`; output contains both `(chough unavailable:`
   and `(specsync unavailable:` annotations and a `✗` line for each;
   `═══ doctor complete ═══` is NOT printed. Fails before the change
   (exit 0 today).
3. `testDoctorSuccessPathStillExitsZero` (old input): temp root + two fake
   child executables (two-line `#!/bin/sh` scripts printing one line and
   exiting 0) injected as the clients → exit 0 and `═══ doctor complete
   ═══` printed. Guards the success contract while the exit code of the
   failure path changes.

Whole-package: `swift build && swift test` stays green.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-5 (doctor fail-fast + failure recording) | `swift test` (full suite): `Executed 144 tests, with 0 failures` — exit 0; `swift build` exit 0. New `TobCommandTests`: `testDoctorMissingRootExitsOneBeforeRunningChildren` drives the real `Doctor` command handler (`Doctor.parse` + `run()`) with `-r <missing>` — exit 1, the plain `no such project root at <path>` line on stderr, no child section printed. `testDoctorUnavailableBinariesExitOneWithFailureLines` injects both executables to non-existent paths via the test seam — exit 1, both `(… unavailable:)` annotations kept, a `✗ … binary failed` line each, no `doctor complete` banner. Mutation check: removing the two `failures.append` lines makes the unavailable-binaries test fail (old exit-0 behaviour) — caught, reverted green. `testDoctorSuccessPathStillExitsZero` (old input): fake zero-exit `#!/bin/sh` children — exit 0, both child lines and `═══ doctor complete ═══` printed. Pre-fix the unavailable and missing-root paths exited 0 with annotations. |
