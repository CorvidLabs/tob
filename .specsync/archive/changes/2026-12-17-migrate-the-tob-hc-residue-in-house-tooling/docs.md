---
change: migrate-the-tob-hc-residue-in-house-tooling
artifact: docs
---

# Docs

- No user-facing documentation changes in this migration: `tob agents` is
  already the documented native verb (docs/AGENTS.md), and the live suite and
  the fledge task lanes are internal tooling.
- `fledge.toml` section comment (the "Subcommand passthroughs" block) updated
  to state that no subcommand is forwarded by `tob` and that the raw `hc`
  passthrough was retired with TOB-15 (q-14-3) — the old line "Only `hc`
  (Herdr Core) is forwarded by `tob`" would have taught a retired surface.
- `scripts/live-suite.sh` comments updated where they described the count
  source (the `hc` terminal list → the `tob agents --json` session list).
- Out of scope (declared in plan.md): the stale "Passthrough commands (`tob
  hc`)" line in the Constraints section of specs/core/requirements.md, the
  `tob hc` entries in specs/core/testing.md, historical CHANGELOG entries,
  research notes and agent blog posts — reported for the human/orchestrator.
