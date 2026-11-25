# Delta — core

QUEST q-6 subquest q-6-5. Two failure lines print to stdout, mixing
diagnostics with the data stream agents parse (TOB-2); both move to stderr
with message text and exit codes unchanged.

## Added

### REQUIREMENT REQ-core-27

`tob` command failure lines SHALL go to the terminal's stderr so stdout
carries data only. `tob vault read` SHALL write its `✗` failure line (note
not readable) to stderr and exit 1, with empty stdout on failure; a
successful read prints the note body on stdout. `tob image 3d` SHALL write
the `ComfyUI isn't running at <base url>; start it in the comfyui terminal`
line to stderr and exit 1. Success output of both commands is unchanged.
Satisfies TOB-2 and TOB-6.

Acceptance Criteria:
- `tob vault read <missing note>`: exit 1, the `✗` line on stderr, stdout
  empty (pinned by a real-path test on the command handler with a temp
  `TOB_VAULT` root).
- `tob image 3d <img>` against an unreachable server: exit 1, the
  isn't-running line on stderr and not on stdout (pinned by a real-path
  test with a dead `--server` port and a real temp image).
- A successful `tob vault read` prints the note body on stdout unchanged;
  the `tob image generate` ComfyUI-down line (already stderr) is
  unchanged.

## Modified

(none)
