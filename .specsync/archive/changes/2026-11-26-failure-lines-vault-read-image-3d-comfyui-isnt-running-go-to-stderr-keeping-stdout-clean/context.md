---
change: failure-lines-vault-read-image-3d-comfyui-isnt-running-go-to-stderr-keeping-stdout-clean
artifact: context
---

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
