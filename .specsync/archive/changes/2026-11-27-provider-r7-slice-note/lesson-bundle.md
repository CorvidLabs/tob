# Lesson bundle: provider-r7-slice-note

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Provider design §12: first implementation slice (Fable r7 scope)
- **Kind**: Feature
- **Specs**: core
- **Paths**: docs/DESIGN-provider-layer.md
- **Acceptance**: DESIGN-provider-layer.md §11 states the 0.3.2-sized first implementation slice exactly as Fable r7 scoped it: ProviderRegistry + providers list + providers test (generic /models probe), deferrals named (add, selection per F3, cloud examples, open questions), URLProtocol-fake testing. No other sections changed; council-approved decisions untouched.

## Evidence

- Verification commit: `efefa72554fd0cfd40666fe2df1ed310ce164b7d`
- Base commit: `d86aa53712cd66368483b84f35ee67611809bc27`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Fable r7 (2026-11-27) reviewed the provider design and found main's council-approved
doc (#36) already covers her blocker (generic /models probe) and the security must
(omlx-only default scoping — on main generalized to origin-bound refs per council).
The only r7 item main lacked is the concrete first-implementation-slice scope.
This change adds §12 with that scope and touches nothing else. PR #48 was closed
in favor of this delta (corvid-agent correctly blocked #48 for rolling back the
approved doc).

## From the change's testing.md

# Testing
Docs-only: verification = git diff shows one appended section; specsync check exit 0.

## Where these lessons go

- `specs/core/context.md`
