---
kind: session
id: 2026-12-04-providers-slice1
aliases: [providers-slice1]
objective: "Implement REQ-core-50 provider registry slice 1: ProviderRegistry (providers.toml parse/validate/resolve-by-name, injectable key resolver), tob providers list + test with the council-pinned probe rules (5s timeout, cross-origin redirect refusal, omlx-only /health pre-probe, keyless no-auth), URLProtocol-fake tests; approved change provider-registry-slice-1-...; the code is already written and smoke-tested on branch providers-slice1 — walk the remaining stages honestly"
intent_scope: ""
modules: []
stage: test
stage_status: active
iteration: 1
callers: []
native_change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
pr: ""
criteria: []
requirements: []
cases: []
design: []
files: []
observations:
  - 2026-12-05-req-core-50-implementation-smoke-tested-on-providers-slice1
  - 2026-12-05-swift-test-507-0-twice-23-new-providerregistrytests-cases
  - 2026-12-05-req-core-50-smoke-tested-after-the-chough-delta-parser-fix
  - 2026-12-05-tc-core-providers-slice1-suite
bugs: []
blockers: []
waiting_on_human:
  - gate: Implementation review of provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
    holds: accept
    drives: review
    opened: 2026-12-05T00:25:04Z
run_consents: []
next: Read scoped intent and native status, then choose the next action within the authorized scope.
---
# Implement REQ-core-50 provider registry slice 1: ProviderRegistry (providers.toml parse/validate/resolve-by-name, injectable key resolver), tob providers list + test with the council-pinned probe rules (5s timeout, cross-origin redirect refusal, omlx-only /health pre-probe, keyless no-auth), URLProtocol-fake tests; approved change provider-registry-slice-1-...; the code is already written and smoke-tested on branch providers-slice1 — walk the remaining stages honestly

## Goal

Implement REQ-core-50 provider registry slice 1: ProviderRegistry (providers.toml parse/validate/resolve-by-name, injectable key resolver), tob providers list + test with the council-pinned probe rules (5s timeout, cross-origin redirect refusal, omlx-only /health pre-probe, keyless no-auth), URLProtocol-fake tests; approved change provider-registry-slice-1-...; the code is already written and smoke-tested on branch providers-slice1 — walk the remaining stages honestly

## Where it stands

## Decisions and why

## What was verified

- [REQ-core-50 implementation smoke-tested on providers-slice1: providers list renders; test omlx live green (ok, 1 model available); dead port fails fast, plain message; keyless and namespaced-ref paths exercised; the /health pre-probe bug (bare server root) found by wire-capture and fixed](evidence/2026-12-05-req-core-50-implementation-smoke-tested-on-providers-slice1.md)
- [swift test 507/0 twice (23 new ProviderRegistryTests cases: parse/validate/resolve/probe/redirect-guard); lint exit 0; rune live leg 8 PASS lines; herdr live leg 7/7](evidence/2026-12-05-swift-test-507-0-twice-23-new-providerregistrytests-cases.md)
- [REQ-core-50 smoke-tested after the chough delta-parser fix: canonical ## Added delta now resolves requirement links (previously 'does not add or modify')](evidence/2026-12-05-req-core-50-smoke-tested-after-the-chough-delta-parser-fix.md)
- [Ran swift test --filter ProviderRegistryTests for TC-core-providers-slice1-suite: passed (exit 0).](evidence/2026-12-05-tc-core-providers-slice1-suite.md)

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
