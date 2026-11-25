# Changelog — vault read and image 3d failure lines go to stderr

- **Fixed**: `tob vault read <missing note>` now writes its `✗ note read
  failed …` line to stderr (exit 1, empty stdout), so a successful read's
  note body is the only thing ever on stdout (quest q-6-5, REQ-core-29).
- **Fixed**: `tob image 3d <img>` against a down ComfyUI server now writes
  `ComfyUI isn't running at <base url>; start it in the comfyui terminal`
  to stderr (exit 1, empty stdout). Message text and exit codes are
  unchanged.
- Success output of both commands is unchanged, pinned by real-path tests.
  Scope note: the `tob image generate` and `tob image status` ComfyUI-down
  probe lines still print to stdout — they are outside this change's
  approved scope (pinned unchanged by
  `testImageGenerateComfyUINotRunningLineUnchangedOnStdout`); a follow-up
  change can move them.
