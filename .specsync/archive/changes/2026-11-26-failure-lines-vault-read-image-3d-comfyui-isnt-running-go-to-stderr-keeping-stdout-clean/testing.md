---
change: failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean
artifact: testing
---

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
