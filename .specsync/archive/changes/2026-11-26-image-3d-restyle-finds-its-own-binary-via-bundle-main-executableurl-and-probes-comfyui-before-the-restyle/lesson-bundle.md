# Lesson bundle: image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Image 3d --restyle finds its own binary via Bundle.main.executableURL and probes ComfyUI before the restyle
- **Kind**: Feature
- **Specs**: core
- **Paths**: <redacted:path>Sources/<redacted:host-name>/Image3D.swift, Tests/TobKitTests/Image3DTests.swift
- **Acceptance**: With --restyle and ComfyUI down: 'tob image 3d <img> --restyle <desc>' exits 1 with the 'ComfyUI isn't running' line BEFORE any restyle render starts — no 'image generate' subprocess spawned, no tob-restyle-* temp dir created (real-path test on the command handler). The restyle subprocess runs this binary's own executable as resolved by Bundle.main.executableURL, not CommandLine.arguments[0] (unit test on the executable-resolution helper the command uses). Runs without --restyle and a live-server run are unchanged (existing behaviour kept green).

## Evidence

- Verification commit: `5ef774696848ed9973b95a38d2b020b27d5e344b`
- Base commit: `4f2dfd76e7467ee80cf91269dd49c39b3c554d4c`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

`Sources/tob/Image3D.swift` (real path; the `tob` component collides with this
machine's host name, so the affected_paths entry is stored redacted, per the
seats-harness record-note precedent, Leif's option-1 ruling 2026-11-25):

1. **Probe order.** `tob image 3d <img> --restyle "<desc>"` starts the restyle
   render (a subprocess `image generate --model qwen-image-2.1`, which takes
   minutes) and only afterwards probes ComfyUI (`GET /system_stats`,
   Image3D.swift:85-91). With ComfyUI down, the user waits for the whole
   restyle render to finish before learning the 3D step cannot run.
2. **Self-location.** The restyle subprocess resolves "this binary" from
   `CommandLine.arguments[0]` (Image3D.swift:181). That is the invocation
   string: relative (`tob` via PATH lookup it never ran), a symlink, or a
   shell-quoted path — not a reliably executable absolute path.
   `Bundle.main.executableURL` is the running executable's resolved absolute
   URL and the correct source.

Constraints: TOB-2 (stable non-interactive output), TOB-6 (fail fast with a
plain message), TOB-9 (test the real command path). No persisted data, no
network beyond the existing local ComfyUI endpoints.

Spec drift to flag (not fixed by this change): `specs/image/requirements.md`
still lists `tob image 3d` under Out of Scope as "announced for later; not
implemented", although the command exists and ships. Module ownership of this
behaviour (core vs image) is an open question for the approver — see the gate
note in `/tmp/reviews/q6-gates.md`.

## From the change's testing.md

# Testing

New file `Tests/TobKitTests/Image3DTests.swift` (real path: the test target
is unchanged, only a new file):

1. `testRestyleProbesComfyUIBeforeStartingTheRender` (real path): build an
   `Image3D` command via ArgumentParser parsing
   `["<real png in temp>", "--restyle", "a cat", "--server",
   "http://127.0.0.1:<free-port>"]` and call its `run()` the way the CLI
   really does. No ComfyUI listens on that port. Assert:
   - throws `ExitCode(1)`;
   - captured output contains `ComfyUI isn't running at
     http://127.0.0.1:<free-port>`;
   - no `[tob image 3d] restyled:` line appears (the render never started);
   - no `tob-restyle-*` directory was created in `FileManager.default
     .temporaryDirectory` (probe happened before the temp dir).
   Without the change this test fails: today the restyle subprocess starts
   first and the command fails later on the probe.
2. `testTobExecutablePathIsTheBundleExecutable`: `tobExecutablePath()`
   returns the existing file whose URL equals
   `Bundle.main.executableURL` (identity, not an assumption that it is the
   tob binary — under `swift test` it is the xctest runner).
3. Regression guard (old input still passes): `image 3d` **without**
   `--restyle` against a dead server port exits 1 with the isn't-running
   line — the pre-existing order for the no-restyle path is unchanged and is
   now pinned.

Whole-package: `swift build && swift test` must stay green, including the
existing `ComfyUITests` fixtures. No mock server is built (house rule): the
absent server on a free port is the test input.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-30 (probe before restyle; bundle executable; renumbered from REQ-core-28 at review round 4 because _tob main's vault-read holds 28) | `swift test` (full suite, commit 60c0b8f): `Test Suite 'All tests' passed` — exit 0; `swift build` exit 0. New `Image3DTests`: `testRestyleProbesComfyUIBeforeStartingTheRender` drives the real `Image3D` command handler (`Image3D.parse` + `run()`) with a real 1x1 PNG and a dead `--server` port — exit 1, the `ComfyUI isn't running at http://127.0.0.1:<port>` line, no `restyled:` line, no `image generate` subprocess. Verified against the old ordering (helper only, probe still after the restyle block): the same test fails with `local subprocess exited with status 1` — the restyle child runs first. `testTobExecutablePathIsTheBundleExecutable` pins `Image3D.tobExecutablePath() == Bundle.main.executableURL` (existing file). Old input: the full pre-existing suite (ComfyUITests fixtures, quest, vault, dashboard, omlx) stays green. This project's fledge defines no fmt/test/lint lanes (`fledge run fmt` → unknown task; the answer, not a failure). |

## Where these lessons go

- `specs/core/context.md`
