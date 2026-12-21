---
change: reconcile-q21-dogfood-with-main-for-0-8-0
artifact: requirements
---

# Requirements

- REQ-core-25 (specs/core/requirements.md): seats resolve from `~/.config/tob/tob.toml` `[seats.<name>]` with fields `runtime`, `model`, `provider`, `harness`. The README seat-shape documentation currently omits `runtime`; this change adds it so user-facing docs match the contract. No requirement text changes — the spec already mandates the field; only the README catches up.
- The five q-21 dogfood fixes (REQ-core-25 seat-list override behavior among them) must survive the merge with main; no requirement is weakened or deleted.

## Delta

See `deltas/core.md` for the spec-scoped delta (documentation-only against REQ-core-25; the spec text itself is unchanged).