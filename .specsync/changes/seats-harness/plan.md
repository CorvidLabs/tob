---
change: seats-harness
---

## Approach
Implement the approved harness design as the first slice: fix `Shell.run`
first (streaming + timeout — everything else shells out through it), then add
the six-op `Harness` protocol with typed outcomes, the `HerdrHarness` backend
per the council-corrected hc 0.1.22 mapping, seat resolution from
`~/.config/tob/tob.toml`, and a minimal CLI surface exercised by real-path
tests.

## Steps

1. `Shell.run` streaming fix + unit test (200 KB child, timeout). Verify
   `tob hc read --lines 200` no longer hangs.
2. `Harness` protocol + typed outcome types (Swift, TobKit).
3. `HerdrHarness` mapping per the design's corrected table; JSON decoding of
   `hc run/send --json` results (`first_message`, `turn`, `status`).
4. `Seat` + seat resolution from `~/.config/tob/tob.toml`; refusals.
5. `tob harness` / `tob seat` minimal command surface (list/run via harness)
   — smallest slice that exercises the trait through the CLI (TOB-9 real path).
6. Real-path test: spawn a real `hc` session in a temp workspace, wait the
   launch turn, send, wait, read, kill.

## Out of scope

Rune-shell backend; Swift rune embed; PlainPTY; provider registry internals;
evidence ledger; XP economy.

## Risks

- `hc` run inside tests needs a writable HC home; use env isolation
  (`HC_HOME`/`RUNE_HOME`-style) — check `hc --skill` for the supported var.
- Streaming `Shell.run` must stay backwards-compatible for existing callers
  (collect-then-return semantics preserved).

## Constraints consulted

Leif's approvals (design gate "I approve", "Yes continue"); approved design
docs (PR #36); TOB-2/4/5/6/9; hc 0.1.22 + rune 0.9.0 CLI facts verified by
the council.
