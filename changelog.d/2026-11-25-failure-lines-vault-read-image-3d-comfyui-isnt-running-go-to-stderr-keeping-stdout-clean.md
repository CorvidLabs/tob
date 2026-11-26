# Changelog — vault read and image 3d failure lines go to stderr

- **Fixed**: `tob vault read <missing note>` now writes its `✗ note read
  failed …` line to stderr (exit 1, empty stdout), so a successful read's
  note body is the only thing ever on stdout (quest q-6-5, REQ-core-29).
- **Fixed**: `tob image 3d <img>` against a down ComfyUI server now writes
  `ComfyUI isn't running at <base url>; start it in the comfyui terminal`
  to stderr (exit 1, empty stdout). Message text and exit codes are
  unchanged.
- Success output of both commands is unchanged, pinned by real-path tests.
- **Fixed** (follow-up to the tob#40 review block, same scope): the three
  remaining failure lines moved to stderr so stdout carries data only —
  `tob vault read`'s REFUSED line (path resolves outside agents/) and the
  `tob image generate` / `tob image status` ComfyUI-down probe line
  (`ComfyUIClient.unavailableMessage`); message text and exit codes
  unchanged, pinned by `testVaultReadRefusedLineGoesToStderr` (planted
  escaping symlink) and
  `testImageGenerateComfyUINotRunningLineGoesToStderr`.
