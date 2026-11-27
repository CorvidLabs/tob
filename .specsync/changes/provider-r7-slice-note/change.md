---
id: provider-r7-slice-note
state: verifying
type: feature
base_commit: d86aa53712cd66368483b84f35ee67611809bc27
---

# Provider-r7-slice-note

## Intent

provider-r7-slice-note

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- DESIGN-provider-layer.md §11 states the 0.3.2-sized first implementation slice exactly as Fable r7 scoped it: ProviderRegistry + providers list + providers test (generic /models probe), deferrals named (add, selection per F3, cloud examples, open questions), URLProtocol-fake testing. No other sections changed; council-approved decisions untouched.

## No-spec Rationale

Not applicable

## Intent

Record Fable r7's first-implementation-slice scope as §11 of the approved design
doc (additive delta). #48 was closed in favor of this delta per corvid-agent's
correct block (the old branch would have rolled back the council-approved doc).
