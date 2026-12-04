---
change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
artifact: design
---

# Design

docs/DESIGN-provider-layer.md §12 as amended by the 2026-12-04 council round
(all three families: READY-WITH-CHANGES; the doc's §12 now carries the pinned
rules). Swift-first:

- `Sources/TobKit/ProviderRegistry.swift` — TOML reading via a minimal parser
  for the pinned schema (no new dependency; the schema is ours and small),
  validation per §3.2 + the name/table-key rule, `resolve(name:)` by explicit
  name, injectable key resolver (default Keychain via `security`; tests
  inject a stub), probe session with 5s timeout + cross-origin redirect
  refusal.
- `Sources/tob/Commands/Providers.swift` — `list` and `test` verbs.
- Additive: no existing file's behavior changes; Tob.swift gains the
  subcommand registration only.

Out of scope (deferred per §12): providers add/key, key copy, seat machinery,
template rebinding, models.json generation.
