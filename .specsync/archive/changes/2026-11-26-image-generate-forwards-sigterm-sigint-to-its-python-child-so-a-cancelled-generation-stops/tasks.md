---
change: image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops
---

## Tasks

- [x] T1 `Shell.runForwardingSignals` in `Sources/TobKit/Shell.swift`:
      SIGTERM/SIGINT handlers forward `kill(childPid, sig)`; save and
      restore the previous dispositions; return the finished `Process`
- [x] T2 `GenerateImage.run()` diffusers branch uses the helper; a
      signal-killed child prints one plain stderr line naming the signal
      and exits `128 + signum`; normal exits (0 and non-zero) behave
      exactly as before
- [x] T3 Unit tests (fake `/bin/sh` child, real `kill(getpid(), sig)`):
      SIGTERM forwarded and mapped to 143, SIGINT mapped to 130, and a
      child exiting 3 on its own keeps status 3 with `.exit` (old input)
- [x] T4 Real-path tests (built binary + fake `tools/image-gen.py` under
      `TOB_WORKSPACE`): SIGTERM → child observed the signal, exit 143;
      SIGINT → 130; normal exit 0 unchanged
- [x] T5 `swift build && swift test` green; `fledge run build` and
      `fledge run test-pi` pass
