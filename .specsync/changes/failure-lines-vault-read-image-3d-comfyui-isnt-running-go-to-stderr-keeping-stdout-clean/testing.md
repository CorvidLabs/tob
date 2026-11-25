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
4. `testImageGenerateComfyUINotRunningLineStaysOnStderr` (old input):
   pins the pre-existing stderr behaviour of the `image generate` sibling
   so the two commands agree.

Whole-package: `swift build && swift test` stays green.
