## Removed

### REQUIREMENT REQ-core-11

`tob hc` (the Herdr Core passthrough) is retired (TOB-15, q-14-3; Leif
2026-12-11, hi/tob.md: "TOB first always"): the raw side door was unrecorded,
uncapped and ungated, and the native verbs now cover the seat loop, the report
channel and the task family (REQ-core-63, REQ-core-64). The `hc` subcommand is
removed from the registered tree — it no longer renders in `tob --help` — and
no argument is ever forwarded to the `hc` binary. An invocation that still
names `hc` SHALL be refused with one plain line on stderr naming the verb
family that replaced it (`tob agent`, `tob task`, `tob harness run`) and exit
1; stdout stays clean. The `hc` binary dependency STAYS: HerdrHarness,
AgentsLive, PartyDps and Dashboard shell out via HcClient, the herdr backend
remains the default harness, and the surfaces that remain on `hc` directly —
attach (human takeover), keys (trust dialogs), machine and `file --on`
(remote), server/update/connect/schema (admin), events, keep, put, label,
`exec --on` — run on the `hc` binary, never through tob.

#### Acceptance Criteria

- AC1: `tob hc <anything>` (including `tob hc -- --help`) exits 1 with the one
  plain refusal line on stderr naming tob agent / tob task / tob harness run;
  stdout is empty; the `hc` binary is never invoked — proven against a fake
  `hc` that records its argv (real-binary test).
- AC2: `hc` no longer renders in `tob --help`, and the registered-surface help
  list no longer carries it (test).
- AC3: the replacement surfaces keep working unchanged: `tob agent <name>
  read|wait|send|interrupt|rm`, `tob task run|read|wait|stop|rm`, `tob
  harness run`, `tob agents --json --all` (their REQ-core-63/64 tests stay
  green).
- AC4: the internal `hc` consumers are untouched: HerdrHarness, AgentsLive,
  PartyDps, Dashboard still shell out via HcClient (their existing tests stay
  green), and `tob env`/`tob doctor` keep their hc probe lines.

#### Source

Criterion TOB-15 (hi/tob.md, Leif 2026-12-11): "the raw herdr passthrough
command is removed from tob entirely, never a fallback." The q-14-1 inventory
step 6 (/tmp/q14-inventory/INVENTORY.md) scopes the removal to `struct Hc`
plus its registration; step 7 declares the residue that stays on the `hc`
binary. The plain refusal (rather than a bare "unknown subcommand") is the
dispatch task's stated preference while docs, scripts and the house
AGENTS.md outside this repo still cite `tob hc` — inventory step 8 defers
those updates to a separate task; the refusal keeps the door honestly closed
and points at the replacement.

## Modified

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.6.0`, whose
subcommands are exactly: `env`, `projects`, `status`, `doctor`, `vault`,
`state`, `log`, `context`, `quest`, `guide`, `image`, `voice`,
`harness`, `seat`, `providers`, `omlx`, `dashboard`, `agent`, `council`,
`party`, `ledger`, `onboard`, `daemon`. The version SHALL be held in a
single shared constant — `TobKit.version`, public static in the TobKit
target — which the CLI's `CommandConfiguration` version, the `TobKit`
instance `version` property, and every other version print (e.g. `tob env`)
SHALL read; no second literal version string SHALL live in the CLI target.
The `daemon` subcommand carries help text in the established one-screen
style (TOB-1). Satisfies TOB-1 (readable help) and TOB-7 (Swift first).

Acceptance Criteria:
- `tob --version` prints `0.6.0`.
- `Tob.configuration.version`, `TobKit().version`, and `TobKit.version`
  are equal in a test, and the current value is pinned to `0.6.0`.
- The pinning test is named `testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease`
  (version-free so future bumps cannot leave a stale name behind).
- `tob --help` prints the abstract and one line per subcommand, each with
  its own `--help`.
- `tob --help` lists `daemon`; `tob daemon --help` exits 0 with usage; no
  existing subcommand other than the retired `hc` (REQ-core-11) changes its
  help or behavior.

The subcommand list drops `hc` (REQ-core-11, retired). The list carries
pre-existing drift this change does not own — it still names `state`, which
does not exist, and omits registered subcommands such as `task` and `agents`
— reported, not silently rewritten here (the approved delta is the only
route to requirement text).

### REQUIREMENT REQ-core-9

`tob guide` SHALL print a copy-pasteable reference. With no topic it lists the four topics
(`hi`, `specsync`, `chough`, `models`). Each topic page states that the corresponding
binary is run directly — `tob` does not forward `chough`, `specsync`, or `hi` — while
`tob status` and `tob doctor` still call them when building dashboards. `tob guide models`
prints the orchestra summary from the loaded roster plus `tob harness run …` launch
examples for the seated templates (the shipped default names `glm53-orchestrator`,
`qwen4-worker`, and `bonsai-worker`), the note that Pi's subagent package is off, the
line that the raw `hc` passthrough is retired — `hc` itself stays installed for the
surfaces that remain on it — and a pointer to `tob omlx status` and `docs/MODELS.md`.

Acceptance Criteria:
- `tob guide models` output includes the served models from the loaded roster and
  `http://127.0.0.1:8000/v1`.
- Every launch example names a template present in `herdr-templates/`; no retired
  template (`flint-*`, `qwen38-*`, `deepseek-*`) appears in a launch example.
- An unknown topic prints `Unknown topic: <t> (use hi | specsync | chough | models)`.
- No guide text claims that `tob` forwards chough, specsync, or hi. Satisfies TOB-1.

### REQUIREMENT REQ-core-14

`Shell` SHALL run child processes with streaming pipe reads: stdout and
stderr SHALL be consumed while the child runs, not after
`waitUntilExit()`, and each run SHALL take an explicit timeout. A child
producing 200 KB of output SHALL complete without hanging. Existing
collect-then-return call sites keep their semantics. Satisfies TOB-2.

Acceptance Criteria:
- A unit test runs a child emitting 200 KB and completes under the timeout.
- `tob agent <name> read --lines 200` on a large transcript completes (no
  hang) — the surviving read surface over the same streaming Shell (the raw
  `tob hc read` passthrough is retired, REQ-core-11).
