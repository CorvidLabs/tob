# Lesson bundle: retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Retire the raw hc passthrough (TOB-15): remove tob's hc subcommand now that the native verbs cover the seat loop, the report channel and the task family; an invocation that still names hc is refused with one plain line pointing at tob agent / tob task / tob harness run, never forwarded; the hc binary dependency stays for HerdrHarness, AgentsLive, PartyDps, Dashboard and the surfaces that remain on hc
- **Kind**: Refactor
- **Specs**: core
- **Paths**: Sources/tob/Commands/Harness.swift, Sources/tob/Tob.swift, Tests/TobKitTests/TobHelpSurfaceTests.swift, Tests/TobKitTests/HcRetirementTests.swift, README.md, docs/AGENTS.md, docs/MODELS.md, docs/DESIGN-harness-layer.md, docs/DESIGN-party-layer.md, herdr-templates/glm53-orchestrator.md, changelog.d/2026-12-17-q-14-3-retire-hc-passthrough.md, .chough/cases/core.hc-retirement.cases.toml
- **Acceptance**: tob hc <anything> (including tob hc -- --help) exits 1 with one plain refusal line on stderr naming tob agent / tob task / tob harness run; stdout stays empty and the hc binary is never invoked (real-binary test against a fake hc that records its argv). hc no longer renders in tob --help and the registered-surface help list no longer carries it. tob guide models teaches the native verbs and no longer teaches tob hc run. README.md, docs/AGENTS.md, docs/MODELS.md, docs/DESIGN-harness-layer.md, docs/DESIGN-party-layer.md and herdr-templates/glm53-orchestrator.md no longer teach tob hc. The internal hc consumers (HerdrHarness, AgentsLive, PartyDps, Dashboard via HcClient) are untouched and their existing tests pass. Full swift test suite green, fledge run lint clean, and the registered chough case TC-core-hc-passthrough-retired runs green.

## Evidence

- Verification commit: `f02856f9acef6a7e73b7d1b3908a36a6a32c1d94`
- Base commit: `8e254695294c91d03989e8d8c5232717ecc67459`
- Verified by: `specsync check --spec core`

## From the change's context.md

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

## From the change's design.md

# Design

No visual surface: this change removes a CLI subcommand and adds an entry-point
refusal; there is nothing to prototype or render. The design lives in the
requirement delta (deltas/core.md) and the plan (plan.md).

The one structural decision worth recording: the retirement is a removal with a
tombstone, not a stub. `struct Hc` and its registration are deleted — `hc`
vanishes from the registered tree and from `tob --help` — and `Tob.main()`
gains one intercept line (the established `interceptUsageClaim` /
`wantsVersionFlag` pattern) that answers an argv whose first token is `hc`
with one plain stderr line naming the replacement verbs and exit 1, before
parse and before the XP pay site. The refusal seam (`HcRetirement`) lives in
`Sources/tob/Commands/Harness.swift` where the passthrough lived, pure over
argv so the entry point is testable, and never touches `HcClient` — the
intercept and the internal hc consumers cannot meet. The guide's launch block
keeps its roster-derived shape (one `tob harness run <seat>` line per member,
template named) so the byte-derived guide property and the WordingDriftTests
seat-name pins hold.

## From the change's testing.md

# Testing

Method: the real built binary (`builtTobExecutable(anchor:)`, the
WordingDriftTests/ProviderKeysTests lookup) run the way a user runs it, against
a fake `hc` that records its argv (the NativeVerbsTests fake-hc pattern) so
"never forwarded" is proven by the fake's silence, not by assertion alone. The
refusal seam is pure over argv (the `interceptUsageClaim` testing pattern), and
the tree change is proven through `Tob.parseAsRoot`, which is the parse the
real entry point calls. No mock-server harness, no RPC double.

Coverage:

- `Tests/TobKitTests/HcRetirementTests.swift` (new): the refusal line names
  `tob agent`, `tob task`, `tob harness run` and is nil for every other argv
  (seat verbs, `hcp`, empty); the real binary exits 1 on `tob hc ls`, `tob hc`,
  `tob hc -- --help` and `tob --as <seat> hc ls` with the plain line on stderr,
  empty stdout, and the fake `hc` never invoked (argv log absent);
  `Tob.parseAsRoot(["hc", ...])` throws — the registered tree no longer carries
  `hc` (fails before the change: the struct parsed); the root help no longer
  renders the retired abstract; a refused claimed invocation writes no
  `usage:hc` ledger row (the intercept exits before the XP pay site).
  Recorded run: 6 tests, 0 failures.
- `Tests/TobKitTests/TobHelpSurfaceTests.swift`: the registered-surface list
  drops `Hc.self` (the help==registered-surface property keeps holding).
- Unchanged and expected green: `NativeVerbsTests` (the replacement surfaces),
  `WordingDriftTests` (the guide's seat-name pins survive the launch-block
  rewrite; the front-door doc pins), the `agent status` fake-hc tests in
  `TobCommandTests` (HcClient consumers untouched), `HarnessRealPathTests`
  (HerdrHarness untouched, honest-skip without hc).
- Full suite: `swift test` — 906 tests, 1 skipped, 0 failures (170.4s),
  exit 0; recorded in tasks.md.
- `fledge run lint` (file/complexity ceilings; Tob.swift must stay ≤ 800).
- Case: `.chough/cases/core.hc-retirement.cases.toml` binds
  `swift test --filter HcRetirementTests`; `chough cases check` exit 0
  (valid), `chough cases run TC-core-hc-passthrough-retired` outcome: passed
  (exit 0, observation `2026-12-17-tc-core-hc-passthrough-retired`).

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-9 | `swift test` full suite 906/0 at eea30c2 and the real binary, orchestrator-verified 2026-12-17: `tob guide` still lists the four topics (hi, specsync, chough, models) and states tob does not forward chough/specsync/hi; `tob guide models` prints the orchestra summary with the seated templates and the launch block teaching `tob harness run <seat> "<task>"`, carrying the line that the raw `hc` passthrough is retired (hc stays installed for the surfaces that remain on it) and the pointer to `tob omlx status` and `docs/MODELS.md`. Pinned by the TobHelpSurfaceTests/guide coverage in the suite. |

## Where these lessons go

- `specs/core/context.md`
