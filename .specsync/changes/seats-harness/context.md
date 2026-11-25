# Context — seats-harness

Leif approved the tob 1.0 design baseline (pi chat t14z, 2026-11-24: "I
approve" on PR #36) and then said "Yes continue" to the adopted council
sequencing. This slice is the first implementation step: the Harness trait
with the herdr-only backend and seat bindings, including the Shell.run
streaming fix (the 64 KB hang Fable measured — `tob hc read --lines N` past
64 KB hangs today).

The design contract is `docs/DESIGN-harness-layer.md` (approved): six-op
trait, herdr mapping checked against hc 0.1.22, detached-supervisor facts,
and `docs/DESIGN-provider-layer.md` §5.1/§7 for the seat binding model.
Constraints: TOB-2 (stable non-interactive output), TOB-4 (never print a
secret), TOB-5 as amended (no env override, no global selection),
TOB-6 (plain non-zero failures), TOB-9 (tests exercise the real path).
