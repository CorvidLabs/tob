---
change: image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops
artifact: testing
---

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
