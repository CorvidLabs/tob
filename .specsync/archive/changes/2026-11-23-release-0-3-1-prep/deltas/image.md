# Delta — image

Two image-module decisions ordered by Leif ("yes all yes", 2026-11-23):

## Added

### REQUIREMENT REQ-image-9

`tob image` SHALL have no default subcommand: the `defaultSubcommand: GenerateImage.self`
line is removed from its command configuration. Any invocation without an explicit
subcommand SHALL print the image command's help with an unknown-subcommand usage error
and exit non-zero — `tob image statsu` can never start a generation with the prompt
"statsu" again (the 0.3.0 agent-safety review finding). `tob image generate …` and all
other explicit subcommands behave exactly as before; REQ-img-1…REQ-img-8 are unchanged.

Acceptance Criteria:
- `tob image statsu` (or any unknown word after `tob image`) prints a usage error and
  exits non-zero without queueing anything; pinned by a test.
- `tob image generate --backend comfyui …` is unchanged (live run still saves a PNG).
  Satisfies TOB-2, TOB-6, TOB-9.

The image spec's `files:` frontmatter no longer claims `Sources/TobKit/TobKit.swift` and
`Sources/tob/Tob.swift`: those files are owned by `specs/core` (they are the CLI and kit
backbone that predate the image module, and core features live in them too). The
duplicate mapping made every unscoped `specsync check` fail with
`Source file has duplicate spec ownership` for both files (quest q-5). The image module
keeps ownership of its own files: `tools/image-gen.py`, `Sources/TobKit/ComfyUI.swift`,
`Sources/tob/Image3D.swift`. Image behaviour implemented inside `Tob.swift` (the command
structs) stays documented here; file ownership and documentation are separate concerns.
Frontmatter edits are made directly at definition time, per the fix-19 precedent.