---
change: image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle
artifact: testing
---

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
