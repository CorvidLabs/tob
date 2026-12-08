---
kind: session
id: 2026-12-04-providers-slice1
aliases: [providers-slice1]
objective: "Implement REQ-core-50 provider registry slice 1: ProviderRegistry (providers.toml parse/validate/resolve-by-name, injectable key resolver), tob providers list + test with the council-pinned probe rules (5s timeout, cross-origin redirect refusal, omlx-only /health pre-probe, keyless no-auth), URLProtocol-fake tests; approved change provider-registry-slice-1-...; the code is already written and smoke-tested on branch providers-slice1 — walk the remaining stages honestly"
stage: test
stage_status: archived
iteration: 1
native_change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
observations:
  - 2026-12-05-req-core-50-implementation-smoke-tested-on-providers-slice1
  - 2026-12-05-swift-test-507-0-twice-23-new-providerregistrytests-cases
  - 2026-12-05-req-core-50-smoke-tested-after-the-chough-delta-parser-fix
  - 2026-12-05-tc-core-providers-slice1-suite
closed: 2026-12-05
outcome: closed-without-done
---
# Implement REQ-core-50 provider registry slice 1: ProviderRegistry (providers.toml parse/validate/resolve-by-name, injectable key resolver), tob providers list + test with the council-pinned probe rules (5s timeout, cross-origin redirect refusal, omlx-only /health pre-probe, keyless no-auth), URLProtocol-fake tests; approved change provider-registry-slice-1-...; the code is already written and smoke-tested on branch providers-slice1 — walk the remaining stages honestly

## Goal

Implement REQ-core-50 provider registry slice 1: ProviderRegistry (providers.toml parse/validate/resolve-by-name, injectable key resolver), tob providers list + test with the council-pinned probe rules (5s timeout, cross-origin redirect refusal, omlx-only /health pre-probe, keyless no-auth), URLProtocol-fake tests; approved change provider-registry-slice-1-...; the code is already written and smoke-tested on branch providers-slice1 — walk the remaining stages honestly

## Where it stands

## Decisions and why

- Closed without done: work shipped: REQ-core-50 provider registry slice 1 (PR #81) — corvid-agent approved after one fix round; 512/0 twice; both live legs green

## What was verified

- REQ-core-50 implementation smoke-tested on providers-slice1: providers list renders; test omlx live green (ok, 1 model available); dead port fails fast, plain message; keyless and namespaced-ref paths exercised; the /health pre-probe bug (bare server root) found by wire-capture and fixed ^2026-12-05-req-core-50-implementation-smoke-tested-on-providers-slice1
- swift test 507/0 twice (23 new ProviderRegistryTests cases: parse/validate/resolve/probe/redirect-guard); lint exit 0; rune live leg 8 PASS lines; herdr live leg 7/7 ^2026-12-05-swift-test-507-0-twice-23-new-providerregistrytests-cases
- REQ-core-50 smoke-tested after the chough delta-parser fix: canonical ## Added delta now resolves requirement links (previously 'does not add or modify') ^2026-12-05-req-core-50-smoke-tested-after-the-chough-delta-parser-fix
- Ran swift test --filter ProviderRegistryTests for TC-core-providers-slice1-suite: passed (exit 0). - a320ee2651b8; limits: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded ^2026-12-05-tc-core-providers-slice1-suite

## Bugs

None.

## Open threads

## Timeline

- 2026-12-04T23:25:02Z · start · intent → intent · providers-slice1 ^t-bd7906
  - revision: 5814850937bdb39369918ab6301757d0adea6274
  - by: unknown agent (hc t14z)
- 2026-12-04T23:25:02Z · advance · intent → design ·  ^t-4e2daf
  - revision: 5814850937bdb39369918ab6301757d0adea6274
  - by: unknown agent (hc t14z)
- 2026-12-04T23:25:02Z · skip · design → plan · design doc amended; implementation is pure additive Swift + CLI ^t-72c430
  - revision: 5814850937bdb39369918ab6301757d0adea6274
  - by: unknown agent (hc t14z)
- 2026-12-05T00:10:27Z · direct-native-write · plan → plan · provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the's lifecycle records changed outside Chough: state.json changed, approvals.json changed, verification-attempts.json added; state draft → approved ^t-96d1da
  - native_change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
  - revision: 8ff451fd8e5238784adbed0190c0a5e70a9f7e1c
  - direct_write:
    - change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
    - files:
      - state.json: changed
      - approvals.json: changed
      - verification-attempts.json: added
    - before_state: draft
    - after_state: approved
  - by: unknown agent (hc t14z)
- 2026-12-05T00:10:27Z · advance · plan → build · native:approved ^t-cf9752
  - native_change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
  - gate: native:approved
  - revision: 8ff451fd8e5238784adbed0190c0a5e70a9f7e1c
  - by: unknown agent (hc t14z)
- 2026-12-05T00:18:40Z · advance · build → test · native:approved ^t-c78206
  - native_change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
  - gate: native:approved
  - revision: 8ff451fd8e5238784adbed0190c0a5e70a9f7e1c
  - by: unknown agent (hc t14z)
- 2026-12-05T00:25:04Z · gate-opened · test → test · Implementation review of provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the ^t-7bba88
  - native_change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
  - revision: 8ff451fd8e5238784adbed0190c0a5e70a9f7e1c
  - holds: accept
  - drives: review
  - by: unknown agent (hc t14z)
- 2026-12-05T00:44:27Z · gate-closed · test → test · Implementation review of provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the ^t-2963df
  - native_change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
  - revision: a648477d57dce0ca6a64ee9813c4e17f4b643b67
  - by: unknown agent (hc t14z)

Closed 2026-12-05: closed-without-done.

## Receipts

```yaml
receipts:
  - id: 2026-12-05-req-core-50-implementation-smoke-tested-on-providers-slice1
    claim: "REQ-core-50 implementation smoke-tested on providers-slice1: providers list renders; test omlx live green (ok, 1 model available); dead port fails fast, plain message; keyless and namespaced-ref paths exercised; the /health pre-probe bug (bare server root) found by wire-capture and fixed"
    result: passed
    revision: 8ff451fd8e5238784adbed0190c0a5e70a9f7e1c
    environment: local hc t14z branch providers-slice1
    content: c28d919f85a1ddd5351b9252d8e435ecbbd73c0fa8dbcfec0839a558f64790a8
    criteria: TOB-6, TOB-4
    observed: 2026-12-05T00:11:18Z
    actor: unknown agent (hc t14z)
  - id: 2026-12-05-swift-test-507-0-twice-23-new-providerregistrytests-cases
    claim: "swift test 507/0 twice (23 new ProviderRegistryTests cases: parse/validate/resolve/probe/redirect-guard); lint exit 0; rune live leg 8 PASS lines; herdr live leg 7/7"
    result: passed
    revision: 8ff451fd8e5238784adbed0190c0a5e70a9f7e1c
    environment: local hc t14z branch providers-slice1
    content: 120dbf1125e8a2a282e4b442c8501a888335ca7b35bbe39301285fdfee66abb4
    criteria: TOB-2, TOB-6
    observed: 2026-12-05T00:18:40Z
    actor: unknown agent (hc t14z)
  - id: 2026-12-05-req-core-50-smoke-tested-after-the-chough-delta-parser-fix
    claim: "REQ-core-50 smoke-tested after the chough delta-parser fix: canonical ## Added delta now resolves requirement links (previously 'does not add or modify')"
    result: passed
    revision: 8ff451fd8e5238784adbed0190c0a5e70a9f7e1c
    environment: local hc t14z branch providers-slice1
    content: 120dbf1125e8a2a282e4b442c8501a888335ca7b35bbe39301285fdfee66abb4
    criteria: TOB-6
    requirements: REQ-core-50
    observed: 2026-12-05T00:24:00Z
    actor: unknown agent (hc t14z)
  - id: 2026-12-05-tc-core-providers-slice1-suite
    claim: "Ran swift test --filter ProviderRegistryTests for TC-core-providers-slice1-suite: passed (exit 0)."
    result: passed
    command: swift test --filter ProviderRegistryTests
    revision: 8ff451fd8e5238784adbed0190c0a5e70a9f7e1c
    environment: local
    content: 120dbf1125e8a2a282e4b442c8501a888335ca7b35bbe39301285fdfee66abb4
    fingerprint: sha256:a320ee2651b8dc33837d2aa8537ec8119138f865a4debb576a7933ef91f3089f
    case: TC-core-providers-slice1-suite
    case_digest: 992f89d7cd0c3e7c55a73807497b5e47db16e1ac56fc008c5e64762c217b1c89
    criteria: TOB-2, TOB-4, TOB-6
    requirements: REQ-core-50
    limitations: outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected; inherited environment variables were not recorded
    observed: 2026-12-05T00:24:07Z
    duration_seconds: 3
    actor: unknown agent (hc t14z)
```
