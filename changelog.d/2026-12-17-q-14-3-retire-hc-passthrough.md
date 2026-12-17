# Changelog — q-14-3: the raw hc passthrough is retired (TOB-15)

- **Removed**: `tob hc` — the raw Herdr Core passthrough that forwarded every
  argument to the `hc` binary. The side door was unrecorded, uncapped and
  ungated, and the q-14-2 native verbs now cover the seat loop, the report
  channel and the task family, so `struct Hc` and its registration are gone:
  `hc` no longer renders in `tob --help` and the registered tree no longer
  parses it.
- **Changed (refusals)**: an invocation that still names `hc` — including
  `tob hc -- --help` and a seat claim before it — is answered at the entry
  point with one plain line on stderr pointing at the verb family that
  replaced it (`tob agent`, `tob task`, `tob harness run`) and exit 1; stdout
  stays clean, nothing is forwarded, and no XP is paid. The refusal is the
  migration path while docs, scripts and the house AGENTS.md outside this repo
  still cite `tob hc` (q-14-1 inventory step 8 defers those updates).
- **Changed (guide)**: `tob guide models` teaches `tob harness run <seat>` per
  roster member (template named) plus the retirement line, instead of `tob hc
  run` launch examples.
- **Unchanged**: the `hc` binary dependency. HerdrHarness, AgentsLive,
  PartyDps and Dashboard still shell out via HcClient, the herdr backend
  remains the default harness, `tob env`/`tob doctor` keep their hc probes,
  and the surfaces that remain on `hc` directly (attach — human takeover,
  keys — trust dialogs, machine/`file --on` — remote, server/update/connect/
  schema — admin, events, keep, put, label, `exec --on`) run on the `hc`
  binary, never through tob (q-14-1 inventory step 7; docs/AGENTS.md declares
  them).
- **Docs**: README.md, docs/AGENTS.md (with the step-7 residue declaration),
  docs/MODELS.md, docs/DESIGN-harness-layer.md, docs/DESIGN-party-layer.md
  and herdr-templates/glm53-orchestrator.md moved off `tob hc`. Declared
  residue, not rewritten here: `scripts/live-suite.sh`'s herdr leg counts
  through `tob hc -- ls --json` and `fledge.toml` carries a `[tasks.hc]` lane
  — both now hit the refusal and are named for the orchestrator; historical
  evidence (docs/evidence/, CHANGELOG.md, journals, archives) is never
  rewritten.
- **Specs**: REQ-core-11 removed; REQ-core-1 (subcommand list drops `hc`),
  REQ-core-9 (`tob harness run` launch examples) and REQ-core-14 (the
  streaming-Shell AC moves to `tob agent <name> read --lines 200`) modified —
  applied by SpecSync on approval, never by hand.
