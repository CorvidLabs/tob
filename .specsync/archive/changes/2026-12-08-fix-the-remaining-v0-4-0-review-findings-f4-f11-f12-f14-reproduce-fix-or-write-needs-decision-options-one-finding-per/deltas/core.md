# Delta — core

Remaining v0.4.0 review findings that touch this module. No requirement text is
modified; the fixes close behaviour gaps against the existing spec. One finding per
commit, each with a test failing before and passing after (TOB-9); full `swift test`
green; CHANGELOG [Unreleased] + README updated to match shipped behaviour.

(harness send/wait)

The harness trait's `send`/`wait` semantics (docs/DESIGN-harness-layer.md, F4
paragraph): a retried send must never resend the input, and a turn no tob process
waited on records `.unobserved` — the typed outcome says so instead of guessing.
`wait(turn:)` returns the recorded outcome for that exact turn even after the terminal
has advanced to later turns.

## Modified

### SPEC SECTION Public API

The herdr backend SHALL record each turn's outcome in the session record when it
observes the turn; a turn no tob process waited on SHALL record `.unobserved`;
`wait` on a recorded turn SHALL return that turn's recorded outcome and SHALL NOT
resend the input.
