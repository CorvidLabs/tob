---
id: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
state: verifying
type: feature
base_commit: 5814850937bdb39369918ab6301757d0adea6274
---

# Provider registry slice 1: providers.toml read+validate+resolve by profile name, tob providers list and test with the council-pinned probe rules (5s timeout, cross-origin redirect refusal, omlx-only health pre-probe, keyless no-auth), injectable key resolver, URLProtocol-fake tests

## Intent

provider registry slice 1: providers.toml read+validate+resolve by profile name, tob providers list and test with the council-pinned probe rules (5s timeout, cross-origin redirect refusal, omlx-only health pre-probe, keyless no-auth), injectable key resolver, URLProtocol-fake tests

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- list prints profiles/refs/counts with stable --json and exit 0; test omlx exits 0 live and fails a dead port in <=5s with a plain message; all validation refusals loud and non-zero; keyless probes without Authorization; URLProtocol-fake tests cover ok/unreachable/unauth/missing-model/redirect-refused/timeout/keyless; swift test 0 failures twice; both live legs green; lint clean.

## No-spec Rationale

Not applicable
