---
change: rune-harness-backend-the-swift-port-satisfying-the-harness-trait-spawn-send-read-wait-ls-kill-with-parity-to-the-ruby
artifact: design
---

# Design

Realizes the approved `docs/DESIGN-rune-swift-port.md` (council delta round 9
pass; Leif approved 2026-11-24). RuneKit mirrors the HLD module table;
in-scope: pty_runner, session, parsers, result. RuneHarness adapts the port
to the Harness trait in DESIGN-harness-layer.md. cli/watch stay Ruby-only.
