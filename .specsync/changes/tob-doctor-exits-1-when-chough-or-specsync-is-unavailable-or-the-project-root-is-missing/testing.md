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
