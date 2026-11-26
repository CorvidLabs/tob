---
change: image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops
artifact: context
---

# Context

Quest q-3 ("Cancelling an image stops the work: Pi Esc, SIGTERM to tob, and
--timeout"), subquest q-3-1. Today `tob image generate` on the diffusers
backend spawns `python3 tools/image-gen.py` with a `Process` (the
`GenerateImage` command in the CLI main source, `Sources/tob/Tob.swift`,
around line 984) and blocks on `waitUntilExit()` with no signal handling.
A cancel that reaches only the `tob` process — the SIGTERM the Pi `/image`
Esc handler sends (`pi-extensions/tob.ts`, `child.kill("SIGTERM")`), or a
SIGTERM from a supervisor or orchestrator — kills the parent and leaves the
Python child running: it keeps generating on the GPU until the model run
finishes. Only a terminal Ctrl-C reaches the child, and even then the
parent dies first, losing the exit status and the plain failure line.

Constraints: TOB-2 (stable non-interactive output, non-zero exit when
something fails), TOB-6 (every failure exits non-zero with a plain message
that says what to do next), TOB-9 (tests exercise the real behaviour: the
command the way it is called, with fakes in the test). The diffusers
shell-out is the only subprocess generation path (REQ-image-7); the comfyui
backend has no child process — its cancel/timeout cleanup is subquest
q-3-2, and the Pi extension's process-group kill plus its test is
subquest q-3-3. Both land beside this change and build on it.

For a session picking this up mid-flight: this Mac's host name is the same
word as the repo's CLI source directory, so the chough leak guard
(REQ-records-006) refuses `change new` path arguments containing the real
CLI file (known open chough bug,
`.chough/bugs/2026-11-22-leak-guard-flags-the-repo-s-own-directory-name-in-declared`).
The affected-path entry is therefore recorded in the redacted form already
used by the approved seats-harness change
(`Sources/<redacted:host-name>/<redacted:host-name>.swift`). Artifacts and
the delta refer to the file as the CLI main source of the `GenerateImage`
command, in the canonical spec's style.
