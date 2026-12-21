---
change: retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the
artifact: docs
---

# Docs

- `changelog.d/2026-12-17-q-14-3-retire-hc-passthrough.md` — the change's
  entry: the passthrough removed (struct + registration, `hc` out of
  `--help`), the plain refusal for invocations that still name `hc`, the
  guide's launch block moved to `tob harness run`, the docs moved off
  `tob hc`, and the declared residue (`hc` binary + consumers stay;
  scripts/live-suite.sh and the fledge `[tasks.hc]` lane; the out-of-repo
  house docs, inventory step 8).
- `README.md` — the agent-terminals table row, the quickstart launch example
  and the command table's `tob hc …` row move to the native verbs
  (`tob agent`, `tob task`, `tob harness run`); the row for `hc` states the
  retirement honestly rather than disappearing without a trace.
- `docs/AGENTS.md` — the "Spawning agents" block teaches the native verbs;
  the inventory step-7 residue is declared: `hc attach` (human takeover),
  `hc keys` (trust dialogs), `hc machine` / `hc file --on` (remote),
  `hc server` / `hc update` / `hc connect` / `hc schema` (admin), `hc
  events`, `hc keep`, `hc put`, `hc label`, `hc exec --on` stay on the `hc`
  binary directly; `hc` remains installed.
- `docs/MODELS.md` — the "`tob hc` — forwards to Herdr Core" row and the
  `tob hc run` example move to the native verbs; the shell-out note drops
  `tob hc` from the list of forwarded binaries.
- `docs/DESIGN-harness-layer.md`, `docs/DESIGN-party-layer.md` — the two
  `tob hc` mentions become the native surface (historical bench evidence in
  docs/evidence/ is not rewritten).
- `herdr-templates/glm53-orchestrator.md` — the "`tob hc run` with the same
  arguments is the same command" sentence is removed (the `hc run --bg …`
  form it aliased stays, and the tob-first forms are the native verbs).
- Help text: the root discussion no longer claims `tob hc` forwards; the
  retirement is stated where the surface is described.
- Out of scope (declared in plan.md): `scripts/live-suite.sh`, the
  `fledge.toml` `[tasks.hc]` lane, the out-of-repo house AGENTS.md and vault
  notes (inventory step 8), historical evidence, specs/core/testing.md.
