# Delta — daemon

## Modified

### SPEC SECTION Public API

The daemon gains the ops call sites for REQ-core-54: `tob daemon rune
spawn/read/kill/status` handle client requests over the daemon-rune socket
(the daemon holds the RuneSession), and the daemon run command gains the
lock-held idempotence path (a second start is a no-op exit 0). The spec's
existing requirements, invariants and behavioral examples are unchanged; the
new behavior's requirements live in core's REQ-core-54.
