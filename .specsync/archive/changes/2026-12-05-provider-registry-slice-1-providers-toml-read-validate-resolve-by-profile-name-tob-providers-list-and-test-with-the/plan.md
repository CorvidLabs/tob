---
change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
artifact: plan
---

# Plan

## Approach

Registry first (parse+validate+resolve), then the probe engine, then the two
CLI verbs, then URLProtocol-fake tests; one live check against the real oMLX
server and one against a dead port for the no-hang proof.

## Out of scope

- Everything in §12's deferred list; no template or Pi-registry changes.

## Steps

1. ProviderRegistry.swift: schema types, TOML subset parser, validation,
   resolve, injectable key resolver.
2. Probe: URLProtocol-friendly client, 5s timeout, redirect refusal, omlx
   health pre-probe, ok predicate (2xx + model ids present).
3. Providers.swift CLI verbs; Tob.swift registration.
4. URLProtocol-fake tests; live omlx test + dead-port no-hang check.
5. Records, lint (new files under ceilings), 484+ tests twice, live legs, PR.

## Risks

- TOML subset parser edge cases — mitigated by loud refusals + tests.
- Redirect refusal needs a custom URLSession delegate — test via fake.

## Constraints Consulted

- TOB-2/5/6/8; REQ-ci-2 ceilings; §12 as amended (council 2026-12-04).
