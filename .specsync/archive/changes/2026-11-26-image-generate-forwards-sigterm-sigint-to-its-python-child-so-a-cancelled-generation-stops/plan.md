---
change: image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops
artifact: plan
---

# Plan

## Approach

New public helper in `Sources/TobKit/Shell.swift`:

```swift
@discardableResult
public static func runForwardingSignals(
    executable: String,
    arguments: [String]
) throws -> Process
```

- Creates the `Process`, runs it with inherited stdio (streaming output
  unchanged), installs SIGTERM/SIGINT handlers whose C body is only
  `kill(childPid, sig)` (async-signal-safe), waits for the child, restores
  the previous signal dispositions, and returns the finished `Process` so
  the caller can read `terminationReason` / `terminationStatus`.
- The child pid sits in a file-private variable set right after
  `task.run()` succeeds; the handler is a no-op while the pid is unset.

The diffusers branch of `GenerateImage.run()` (CLI main source, around line
984) calls the helper instead of the raw `Process` and maps the exit:

- `terminationReason == .uncaughtSignal` — one plain stderr line,
  `[tob image] generation stopped by SIGTERM (forwarded to image-gen.py)`
  (SIGINT likewise), and `throw ExitCode(128 + Int(terminationStatus))`.
- Non-zero normal exit — the existing line
  `image-gen.py exited with status N using <python>` and the same exit code.
- Exit 0 — unchanged (the child prints its own saved-file line).

## Out of scope

- The comfyui backend (no subprocess; its cancel/timeout cleanup — deleting
  or interrupting only tob's own prompt_id — is subquest q-3-2).
- `tob image 3d` (q-3-2).
- The Pi `/image` extension's whole-process-group kill and its extension
  test (q-3-3).
- Changing how `tools/image-gen.py` handles signals itself; the default
  SIGTERM/SIGINT death of the Python child is the stop.
- Replacing the blocking `waitUntilExit()` with structured concurrency
  (existing pattern, kept as-is).

## Steps

1. Add `Shell.runForwardingSignals` to `Sources/TobKit/Shell.swift`
   (handler + pid variable + disposition save/restore).
2. Point the `GenerateImage.run()` diffusers branch at the helper; add the
   signal-exit mapping and the stderr line.
3. Unit tests in `Tests/TobKitTests/ShellStreamingTests.swift`: fake shell
   child, real `kill(getpid(), sig)` from the test process, marker-file
   evidence (SIGTERM, SIGINT, and a normal non-zero exit for old input).
4. Real-path tests in `Tests/TobKitTests/TobCommandTests.swift`: the built
   debug `tob` binary next to the xctest bundle, a fake
   `tools/image-gen.py` (stdlib only) under a temp `TOB_WORKSPACE`, real
   SIGTERM / SIGINT to the binary, plus a normal exit-0 run.
5. `swift build && swift test` green; `fledge run build` and `fledge run
   test-pi` stay green (the Pi extension is untouched here).

## Risks

- A signal arriving in the milliseconds between `Process()` creation and
  `task.run()` has no pid to forward to; the parent would continue and the
  child would then run to completion. Accepted: the window is tiny and the
  caller can send the signal again. Noted here, not handled in this change.
- The C signal-handler body must stay async-signal-safe: only `kill()` in
  it. All printing and exit mapping happens on the normal exit path after
  `waitUntilExit()` returns.
- The real-path test depends on the SwiftPM layout (debug `tob` binary next
  to the `.xctest` bundle, which `swift test` produces). If the binary is
  not found the test skips with a message — it must never pass silently.

## Constraints consulted

- TOB-2 / TOB-6: non-zero exit, one plain line naming what happened.
- TOB-9: the real command path is tested as called, with fakes in the test;
  the helper test is the fake-child layer, not a replacement for it.
- House rule from 2026-11-21: when logic moves into a helper, the command
  the way it is really called is tested too (both layers, not one).
- Chough leak guard (REQ-records-006) and the known open chough bug on this
  Mac: the affected-path entry keeps the redacted form established by the
  seats-harness change.
