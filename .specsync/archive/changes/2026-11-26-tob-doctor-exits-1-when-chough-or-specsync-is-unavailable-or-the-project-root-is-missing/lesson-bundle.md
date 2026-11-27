# Lesson bundle: tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob doctor exits 1 when chough or specsync is unavailable or the project root is missing
- **Kind**: Feature
- **Specs**: core
- **Paths**: <redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift, Tests/TobKitTests/TobCommandTests.swift
- **Acceptance**: a) Doctor with a missing root ('-r <no-such-dir>') exits 1 with a plain 'no such project root' line BEFORE any child is launched. b) Doctor with a non-launchable chough or specsync executable (injected clients pointing at missing paths, real command handler) completes the report but exits 1, keeping the existing '(chough unavailable: …)'/'(specsync unavailable: …)' annotations and adding a '✗' failure line per missing binary. c) Old input still passes: with both children succeeding the command still exits 0 and prints '═══ doctor complete ═══' (pinned with fake zero-exit children); a child that reports failure still exits 1 as today. Satisfies TOB-6.

## Evidence

- Verification commit: `8e5a684dd878fddd5701b08112823fcadba16457`
- Base commit: `a0124161d4f81c5df42feb75492947f152b468e6`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

`tob doctor` (`Doctor.run()` in `Sources/tob/Tob.swift`, catch branches at
:119-121 and :136-138) annotates a missing binary or a child that cannot be
launched — `(chough unavailable: …)` / `(specsync unavailable: …)` — and then
prints `═══ doctor complete ═══` and exits 0. A broken toolchain therefore
looks healthy to the agent that runs doctor to check it (TOB-6 violation:
"nothing fails silently", and TOB-2 for shell agents).

Missing root: with `-r <no-such-dir>` the children are launched with
`currentDirectory` set to a path that does not exist, `process.run()` throws,
and the same catch-and-exit-0 path swallows it.

The success/child-failure exit behaviour already works: any child-reported
failure lands in `failures` and the report exits 1. Only the two
unavailable-catches and the missing-root case are unreported.

REQ-core-5 documents the old behaviour ("the report still completes") and
also claims the command "exits 0 when a child reports failure (current
behaviour)" — the second sentence is stale against the code, which already
exits 1 on child failure via the `failures` list. The delta rewrites
REQ-core-5 to match the intended behaviour and drops the stale sentence.

Record note: `affected_paths` stores the CLI source file redacted
(`<redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift`);
the real path is `Sources/tob/Tob.swift` (host-name collision,
seats-harness option-1 precedent).

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
