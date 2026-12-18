---
change: retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the
artifact: context
---

# Context

Leif, 2026-12-11, in pi chat (hi/tob.md, TOB-15): "I'm noting that you're still
using TOB space HC for the commands, where I think we should just remove that
command entirely from Tob, and we should just uh always just use Tob to talk to
the agents and and that stuff. Like it should just be Tob first always and that
should help drive and and everything." TOB-15 is the pinned criterion: tob talks
to agents through its own verbs — the raw herdr passthrough removed entirely,
never a fallback.

The prerequisite landed in q-14-2 (shipped, branch `feat/tob-native-verbs`, this
branch's base): the seat observation/control verbs (`agent read|wait|interrupt|
rm`), the addressed report channel (`agent send --address`), the `task` family
(`task run|read|wait|stop|rm`) over the Harness trait, `agents --json --all`,
and the XP hooks — REQ-core-63/64. The q-14-1 inventory
(/tmp/q14-inventory/INVENTORY.md) step 6 is this change: delete `struct Hc`
(the raw passthrough that forwards argv to the `hc` binary) and its registration
in `Sources/tob/Tob.swift`. The inventory is explicit that the `hc` binary
dependency STAYS: HerdrHarness, AgentsLive, PartyDps and Dashboard shell out via
HcClient, and the herdr backend remains the default harness.

The dispatch task's behavior note: `tob hc ...` invocations should either vanish
from `--help` (outright removal) or refuse with a plain line pointing at the
verb family that replaced it (`tob agent` / `tob task` / `tob harness run`) if a
deprecation shim is kept — and the honest refusal shim is preferred "if any doc
or script still cites it (grep the repo to decide)". The grep found live
citations beyond the docs this change updates: `scripts/live-suite.sh` counts
herdr terminals through `tob hc -- ls --json`, `fledge.toml` carries a
`[tasks.hc]` lane wrapping `tob hc $@`, and the house AGENTS.md plus vault notes
outside this repo still teach `tob hc run/read/ls` — inventory step 8 defers
those updates to a separate task. The change therefore removes the subcommand
outright (struct + registration; `hc` vanishes from `--help`) AND answers an
invocation that still names `hc` with one plain refusal line before parse —
never a forward, never a bare "unknown subcommand".

Constraints already in the code that this change must honor: TOB-2/TOB-6 (plain
refusals, non-zero exit, stdout clean — failure lines ride stderr), the 800-line
file ceiling and complexity-15 ceiling (`fledge run lint`; `Sources/tob/Tob.swift`
sits at 799 lines, so the intercept stays one line and the refusal seam lives in
`Sources/tob/Commands/Harness.swift`), REQ-core-41/TOB-10 (a refused invocation
pays no XP — the intercept exits before the pay site), and the q-14-2 lesson that
post-approval delta drift is byte-exact (the delta is written once, complete).
