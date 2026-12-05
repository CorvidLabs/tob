# Lesson bundle: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Provider registry slice 1: providers.toml read+validate+resolve by profile name, tob providers list and test with the council-pinned probe rules (5s timeout, cross-origin redirect refusal, omlx-only health pre-probe, keyless no-auth), injectable key resolver, URLProtocol-fake tests
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/ProviderRegistry.swift, Sources/tob/Commands/Providers.swift, Sources/tob/Tob.swift, Tests/TobKitTests/ProviderRegistryTests.swift, docs/DESIGN-provider-layer.md
- **Acceptance**: list prints profiles/refs/counts with stable --json and exit 0; test omlx exits 0 live and fails a dead port in <=5s with a plain message; all validation refusals loud and non-zero; keyless probes without Authorization; URLProtocol-fake tests cover ok/unreachable/unauth/missing-model/redirect-refused/timeout/keyless; swift test 0 failures twice; both live legs green; lint clean.

## Evidence

- Verification commit: `cf486eeae5db5345b5d80db2d4865a9351b805d2`
- Base commit: `5814850937bdb39369918ab6301757d0adea6274`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

9/10 plan items 3–4 (providers/runtimes). The design was Leif-approved
2026-11-24; the 2026-12-04 three-family council (qwen38 + glm53 + grok) found
READY-WITH-CHANGES with convergent must-fixes now written into §12. This
change implements slice 1 exactly as amended.

## From the change's design.md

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

## From the change's testing.md

# Testing

- URLProtocol-fake tests: ok / unreachable / unauthenticated / missing model /
  redirect refused / timeout / keyless no-auth.
- Live: `tob providers test omlx` green; dead port fails ≤5s.
- lint exit 0 (new files under 800); swift test twice; both live legs.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-50 | URLProtocol-fake suite 28/0 (added: duplicate profile refusal, duplicate model table refusal, missing model fields refusal, both probes carry the pinned 5s timeout, cross-origin 3xx reports the refusal) (parse/validate/resolve, probe rules incl. redirect-guard and keyless no-auth); swift test 507/0 twice; lint exit 0; live: providers list renders, test omlx green (ok, 1 model available), dead port fails fast with a plain message; the /health pre-probe bug was wire-captured and fixed to request root/health. |

## Where these lessons go

- `specs/core/context.md`
