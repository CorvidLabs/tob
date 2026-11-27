# Lesson bundle: failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Failure lines (vault read, image 3d ComfyUI-isnt-running) go to stderr, keeping stdout clean
- **Kind**: Feature
- **Specs**: core
- **Paths**: <redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift, <redacted:path>Sources/<redacted:host-name>/Image3D.swift, Tests/TobKitTests/TobCommandTests.swift
- **Acceptance**: a) 'tob vault read <missing note>' exits 1 with the existing '✗ note read failed …' line on STDERR and empty stdout (real-path test on VaultRead with a temp TOB_VAULT root; new captureStderr helper). b) 'tob image 3d <img>' against an unreachable server exits 1 with the existing 'ComfyUI isn't running at …' line on STDERR and not on stdout (real-path test on the Image3D handler with a dead --server port and a real temp PNG). c) Old input still passes: successful 'tob vault read' prints the note body on stdout unchanged, and 'tob image generate' ComfyUI-down line (already stderr) is untouched. Satisfies TOB-2 (stable stdout for shell agents).

## Evidence

- Verification commit: `c9e090926fcbe7b5dee7d7755fda5d127badd785`
- Base commit: `2af7bbe75c80cdad601ad409a68d63edac4d7939`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Two command failure lines print to stdout, mixing diagnostics with data on
the stream agents parse (TOB-2):

1. `tob vault read <missing note>` — `VaultRead.run()`
   (`Sources/tob/Tob.swift`:2104-2107) prints `✗ note read failed …` via
   `print` (stdout) and exits 1. Sibling commands (`vault add`, `quest …`)
   already write their failure lines to stderr.
2. `tob image 3d` with ComfyUI down — `Image3D.run()`
   (`Sources/tob/Image3D.swift`:89) prints `ComfyUI isn't running at …` via
   `print` (stdout). The `tob image generate` equivalent
   (`Sources/tob/Tob.swift`:1068) already writes the same line to stderr,
   and TobKit exposes the message as
   `ComfyUIClient.unavailableMessage(baseURL:)`.

Overlaps with quest q-6-1: that change moves this same probe block earlier
in `Image3D.run()`. The edits are independent (move vs stream) but touch the
same lines — implement in approval order, and if both land on this branch
the later one rebases onto the moved block.

Record note: `affected_paths` stores both CLI source files redacted
(`<redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift`,
`<redacted:path>Sources/<redacted:host-name>/Image3D.swift`); the real
paths are `Sources/tob/Tob.swift` and `Sources/tob/Image3D.swift`
(host-name collision, seats-harness option-1 precedent).

## Correction note (implementation, 2026-11-25)

The delta's AC said the `tob image generate` ComfyUI-down line was "already stderr". It is not: the generate probe failure (`runComfyUIImageGeneration`, the `systemStats` catch) prints `ComfyUIClient.unavailableMessage` to stdout, as does `tob image status`. The stderr isn't-running line in the generate flow is the mid-wait `.unreachable` from `waitForPrompt`. The approved scope names only `vault read` and `image 3d`, so both stdout lines are left unchanged and pinned by `testImageGenerateComfyUINotRunningLineUnchangedOnStdout`. A follow-up change is needed to move the generate/status lines if Leif wants them on stderr.

## Merge note (review round 4, item 2 — Fable, relayed by t14z 2026-11-25)

At merge time this change touches the same `VaultRead.run` switch that _tob
main's q-4 vault work (0984e34) extended with the symlink **refused** line,
which _tob main still prints to stdout via `print()`. The refused branch
must also be routed to stderr when the branches merge — REQ-core-29's AC
("its `✗` failure line (note not readable) to stderr") covers it. A
real-path test with a planted escaping symlink (analogous to
`testVaultReadFailureLineGoesToStderr`) cannot be added in THIS checkout:
this clone's `readVaultNote` has no refused result or message at all
(missing and path-escaping both return nil and print the same line), so the
refused line only exists post-merge. The test must land in the merge PR
alongside the stderr routing.

## From the change's testing.md

# Testing

`Tests/TobKitTests/TobCommandTests.swift`. Add a `captureStderr` helper
(mirror of the existing `captureStdout`, dup2 on STDERR_FILENO with the
same restore-on-every-path discipline); capture both streams in one run
where a test asserts on both.

1. `testVaultReadFailureLineGoesToStderr` (new): temp `TOB_VAULT` root
   (setenv, cleared in defer), no note present;
   `VaultRead.parseAsRoot(["agents/inbox/nope.md"])` + `run()` →
   `ExitCode(1)`; stderr contains `✗ note read failed`; stdout is empty.
   Fails before the change (the line is on stdout).
2. `testImage3DComfyUINotRunningLineGoesToStderr` (new): a real 1×1 PNG
   written to a temp dir; `Image3D` parsed with
   `["<png>", "--server", "http://127.0.0.1:<dead-port>"]` (no ComfyUI
   there) + `run()` → `ExitCode(1)`; stderr contains `ComfyUI isn't
   running at http://127.0.0.1:<dead-port>`; stdout does not. Fails before
   the change (the line is on stdout).
3. `testVaultReadSuccessPrintsNoteBodyOnStdout` (old input): temp
   `TOB_VAULT` with `agents/inbox/note.md`; successful read → exit 0, note
   body on stdout, stderr empty.
4. `testImageGenerateComfyUINotRunningLineUnchangedOnStdout` (old input):
   pins the pre-existing behaviour of the `image generate` sibling, which
   is OUTSIDE this change's approved scope: its ComfyUI-down probe line
   prints to stdout (the `image status` command's line does too) and both
   stay on stdout unchanged. Note: the delta's AC described the generate
   line as "already stderr" — inaccurate; the stderr line in the generate
   flow is the mid-wait unreachable, a different message site. Flagged in
   context.md and the gate report for the approver.

Whole-package: `swift build && swift test` stays green.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-29 (failure lines on stderr; stdout clean) | `swift test` (full suite): `Executed 152 tests, with 0 failures` — exit 0; `swift build` exit 0. New `TobCommandTests` (real-path command tests, both streams captured with a `captureBothStreams` helper): `testVaultReadFailureLineGoesToStderr` — temp `TOB_VAULT`, missing note, `VaultRead.parse(["agents/inbox/nope.md"])` → exit 1, `✗ note read failed` on stderr, stdout empty. `testVaultReadSuccessPrintsNoteBodyOnStdout` (old input) — note body on stdout, stderr empty. `testImage3DComfyUINotRunningLineGoesToStderr` — real 1×1 PNG, dead `--server` port, `Image3D.parse` → exit 1, `ComfyUI isn't running at http://127.0.0.1:<port>` on stderr, absent from stdout. `testImageGenerateComfyUINotRunningLineUnchangedOnStdout` (old input, scope boundary) — the generate probe line stays on stdout unchanged (out of approved scope; the delta's "already stderr" AC description is inaccurate and is corrected in context.md). Mutation check: restoring both prints to stdout makes the two new stderr tests fail (2 tests, 4 assertion failures) — caught, reverted green. |

## Where these lessons go

- `specs/core/context.md`
