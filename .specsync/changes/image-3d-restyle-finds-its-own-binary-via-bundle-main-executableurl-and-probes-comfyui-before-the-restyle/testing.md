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
