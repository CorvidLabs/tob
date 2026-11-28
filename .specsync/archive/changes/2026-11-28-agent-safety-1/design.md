---
change: agent-safety-1
artifact: design
---

# Design

- `HerdrHarness.wait(session:timeout:)` shells to `hc read <session>` (or the hc
  wait/read surface) honouring the timeout; `send` no longer blocks without one.
  Callers updated in the same commit.
- Advisor poll: per-advisor sequence spawn-if-needed -> consume launch handle ->
  one send -> wait on the reply turn against the shared round deadline (recomputed
  per member); verdict text = the reply turn's output; outcome map keeps collected
  verdicts on a later member's error; round exit non-zero unless every advisor
  returned a verdict.
- One seats file: `SeatsConfig` becomes the single parser over `~/.config/tob/tob.toml`
  (`[seats.<name>]` tables, optional `role`, `harness`, `template`, `model`);
  Tob.swift's second parser and duplicate seat struct are deleted.
- Ledger v2 rows: `{seq, ts, actor, kind, work_item, claim, evidence, witness,
  prev_hash}`; head hash stored alongside; `verify` re-walks and compares.
- Binding digest: sha256 over (seat name, template, harness, model) — compared at
  spawn; mismatch refuses naming cast-time and current values.
