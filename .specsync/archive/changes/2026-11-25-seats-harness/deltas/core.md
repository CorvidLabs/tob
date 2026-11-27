# Delta — core

Implements the first 1.0 slice approved at the design gate (PR #36, Leif,
2026-11-24): the Harness trait with the herdr-only backend, seat bindings,
and the Shell.run streaming fix (the measured 64 KB hang).

## Modified

### REQUIREMENT REQ-core-14

`Shell` SHALL run child processes with streaming pipe reads: stdout and
stderr SHALL be consumed while the child runs, not after
`waitUntilExit()`, and each run SHALL take an explicit timeout. A child
producing 200 KB of output SHALL complete without hanging. Existing
collect-then-return call sites keep their semantics. Satisfies TOB-2.

Acceptance Criteria:
- A unit test runs a child emitting 200 KB and completes under the timeout.
- `tob hc read --lines 200` on a large transcript completes (no hang).

## Added

### REQUIREMENT REQ-core-24

tob SHALL define a `Harness` protocol with six operations —
`spawn(name, task, cwd, options) -> (SessionID, TurnHandle)`,
`send(session, text) -> TurnHandle`, `read(session) -> Transcript`,
`wait(turn, timeout) -> Outcome`, `ls() -> [SessionRef]`, and
`kill(session)` — and SHALL provide `HerdrHarness`, the herdr-only backend,
implemented by shelling out to `hc`. The mapping SHALL match the installed
`hc` CLI: `send` text is positional and returns `{turn, status, started,
wait}` (with `--wait` blocking for the settle outcome); `wait` has no
`--turn` option, so per-turn outcomes come from `send --wait` or from the
launch turn recorded via `hc run --json` `first_message.turn` (`sent ==
false` means a refused launch with `reason`; a plain command run yields a
`.no_turn` launch handle whose `wait` returns immediately). Outcomes SHALL
be typed (`done`, `blocked`, `error`, `message`, plus `.no_turn` and
`.unobserved`). Satisfies TOB-2 and TOB-9.

Acceptance Criteria:
- A real-path test drives a real `hc` session in an isolated workspace:
  spawn -> wait launch turn -> send -> wait -> read -> kill, asserting typed
  outcomes.
- Refused launches (`.sent == false`) surface as an error outcome carrying
  the reason.

### REQUIREMENT REQ-core-25

tob SHALL resolve seats from `~/.config/tob/tob.toml` `[seats.<name>]`
(fields: `runtime`, `model`, `provider`, `harness`). Resolution SHALL be by
explicit binding only: no environment variable and no global pointer may
override a seat's provider or harness (TOB-5 as amended). Unknown seat,
harness or provider names SHALL exit non-zero with a plain message naming
the problem (TOB-2, TOB-6). Seats reference provider profiles by name only;
no key material is read in this slice (TOB-4).

Acceptance Criteria:
- `tob seat list` prints configured seats or a plain empty-state line.
- A seat naming an unknown harness exits non-zero with a plain message.
- No environment variable changes a resolved seat's binding (test).
