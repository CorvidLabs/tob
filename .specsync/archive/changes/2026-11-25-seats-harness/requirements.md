---
change: seats-harness
---

## Requirements

R1 (Shell.run streaming): `Shell.run` must read the child's stdout/stderr
while the child runs, with an explicit timeout; a child producing 200 KB
must complete. The 64-70 KB hang (measured 2026-11-24, Fable; reproduces via
`tob hc read --lines 200`) is the regression this fixes.

R2 (Harness trait): a `Harness` protocol with exactly the six council-approved
ops — `spawn -> (SessionID, TurnHandle)`, `send -> TurnHandle`, `read`,
`wait(turn, timeout)`, `ls`, `kill`. Typed outcomes (`done / blocked / error /
message`, plus `.no_turn` for turn-less launches and `.unobserved` for
never-waited turns).

R3 (HerdrHarness): implement the trait over `hc 0.1.22`'s real CLI: send text
positional; per-turn outcomes from `send --wait` or the launch turn from
`hc run --json` (`first_message.turn`; `sent == false` -> refused launch with
reason; plain command run -> `.no_turn`).

R4 (Seat bindings): seats live in `~/.config/tob/tob.toml`
(`[seats.<name>]`: runtime, model, provider, harness). Resolution is by
explicit binding only — no env override, no global selection (TOB-5 amended).
Unknown names refuse with a plain non-zero message (TOB-2, TOB-6).

R5 (Secrets): nothing in this slice reads or prints a key; seats reference
provider profiles by name only (TOB-4).
