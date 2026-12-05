---
kind: evidence
id: 2026-12-05-tc-core-providers-slice1-suite
aliases: []
claim: "Ran swift test --filter ProviderRegistryTests for TC-core-providers-slice1-suite: passed (exit 0)."
result: passed
evidence_kind: product-test
method: automated
track: functional
case: [TC-core-providers-slice1-suite]
case_digest: [992f89d7cd0c3e7c55a73807497b5e47db16e1ac56fc008c5e64762c217b1c89]
command: [swift, test, --filter, ProviderRegistryTests]
exit_code: 0
duration_seconds: 3
revision: 8ff451fd8e5238784adbed0190c0a5e70a9f7e1c
content: 120dbf1125e8a2a282e4b442c8501a888335ca7b35bbe39301285fdfee66abb4
environment: local
fingerprint: sha256:a320ee2651b8dc33837d2aa8537ec8119138f865a4debb576a7933ef91f3089f
criteria: [TOB-2, TOB-4, TOB-6]
requirements: [REQ-core-50]
contracts: [specs/core/core.spec.md]
limitations:
  - outcome rests on the exit code and the declared output fragments; the command's own assertions are not inspected
  - inherited environment variables were not recorded
observed: 2026-12-05T00:24:07Z
actor:
  - terminal: t14z
---
**Ran swift test --filter ProviderRegistryTests for TC-core-providers-slice1-suite: passed (exit 0).**

Recorded as passed in local at revision 8ff451fd8e52, observed 2026-12-05T00:24:07Z. The raw log stays in the machine-local store.
