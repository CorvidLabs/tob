# Delta — core

QUEST q-6 subquest q-6-1. `tob image 3d` lives in
`Sources/tob/Image3D.swift` (file ownership: image spec) and is still
unspecified — `specs/image/requirements.md` lists it as "announced for
later". Per the task instruction this change is declared `--spec core`; the
module-ownership question is flagged for the approver (gate note).

## Added

### REQUIREMENT REQ-core-28

`tob image 3d <img> --restyle "<desc>"` SHALL probe the ComfyUI server
(`GET /system_stats`, honouring `--server`) before starting the restyle
render. When the server is unreachable the command SHALL exit 1 with the
existing `ComfyUI isn't running at <base url>; start it in the comfyui
terminal` line, without spawning the restyle `image generate` subprocess and
without creating its temp directory. The restyle subprocess SHALL run this
binary's own executable as resolved by `Bundle.main.executableURL` (falling
back to the invocation string only where the bundle carries no executable),
never the raw `CommandLine.arguments[0]`. Runs without `--restyle` and the
upload → queue → poll → download flow against a reachable server are
unchanged. Satisfies TOB-2, TOB-6 and TOB-9.

Acceptance Criteria:
- With `--restyle` and a dead `--server` port, the command exits 1 with the
  isn't-running line, prints no `restyled:` line, and creates no
  `tob-restyle-*` temp directory (real-path test on the command handler).
- The executable used for the restyle subprocess equals
  `Bundle.main.executableURL` (unit test on the resolution helper the
  command uses).
- `image 3d` without `--restyle` against a dead server still exits 1 with
  the isn't-running line (existing behaviour pinned).

## Modified

(none)
