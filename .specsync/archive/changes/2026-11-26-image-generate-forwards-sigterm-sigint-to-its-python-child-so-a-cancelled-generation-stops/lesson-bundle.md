# Lesson bundle: image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Image generate forwards SIGTERM/SIGINT to its Python child so a cancelled generation stops
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/<redacted:host-name>/<redacted:host-name>.swift, Sources/TobKit/Shell.swift, Tests/TobKitTests/ShellStreamingTests.swift, Tests/TobKitTests/TobCommandTests.swift
- **Acceptance**: SIGTERM sent to a running 'tob image generate' (diffusers backend) reaches the Python child (the child observes the signal and stops) and tob exits non-zero (128+signum); SIGINT is forwarded the same way (130); a generation that finishes normally is unaffected (exit 0, image saved); when the child exits on its own with non-zero, the current behaviour (plain line + same non-zero exit) is unchanged. A unit test exercises the forwarder with a fake child process and a real signal, and a real-path test runs the built tob binary with a fake image-gen script under TOB_WORKSPACE and signals it.

## Evidence

- Verification commit: `222d2e8bc8c1afb65df318da9be42cbd8dbdcc8a`
- Base commit: `4f2dfd76e7467ee80cf91269dd49c39b3c554d4c`
- Verified by: `specsync check --spec core`

## From the change's context.md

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

## From the change's testing.md

# Testing

- Unit (fake child, real signal — the TOB-9 seam):
  `Shell.runForwardingSignals` runs `/bin/sh -c` with a script that traps
  TERM and INT, writes a marker file, and exits 128+signum. While the
  helper waits, the test signals the test process itself with
  `kill(getpid(), SIGTERM)` / `kill(getpid(), SIGINT)`. Asserts: the marker
  file appears (the child observed the signal), the helper returns,
  `terminationReason == .uncaughtSignal` with the signum mapping to 143 /
  130. A third case runs a child that exits 3 on its own: status 3 and
  `.exit` — old input keeps old behaviour.
- Real path (the command the way it is really called): the test locates the
  debug `tob` binary next to the xctest bundle (SwiftPM `swift test`
  layout), writes a fake `tools/image-gen.py` (stdlib only: installs
  SIGTERM/SIGINT handlers that write the signal name to a marker file and
  exit 128+signum, prints a ready line, then sleeps), points
  `TOB_WORKSPACE` at that temp directory, and runs
  `tob image generate <prompt>`. It waits for the child's ready marker,
  sends SIGTERM (expects exit 143 and `SIGTERM` in the marker), and in a
  second case SIGINT (130 and `SIGINT`); a third case lets the fake script
  exit 0 on its own (old input: exit 0, no signal involved). If the binary
  is not next to the bundle the test skips with a message — never a silent
  pass.
- Full gate: `swift build && swift test` (whole suite green), `fledge run
  build`, and `fledge run test-pi` (unaffected — the Pi extension is not
  touched by this change).

## Where these lessons go

- `specs/core/context.md`
