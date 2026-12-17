---
id: retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the
state: verifying
type: refactor
base_commit: 8e254695294c91d03989e8d8c5232717ecc67459
---

# Retire the raw hc passthrough (TOB-15): remove tob's hc subcommand now that the native verbs cover the seat loop, the report channel and the task family; an invocation that still names hc is refused with one plain line pointing at tob agent / tob task / tob harness run, never forwarded; the hc binary dependency stays for HerdrHarness, AgentsLive, PartyDps, Dashboard and the surfaces that remain on hc

## Intent

Retire the raw hc passthrough (TOB-15): remove tob's hc subcommand now that the native verbs cover the seat loop, the report channel and the task family; an invocation that still names hc is refused with one plain line pointing at tob agent / tob task / tob harness run, never forwarded; the hc binary dependency stays for HerdrHarness, AgentsLive, PartyDps, Dashboard and the surfaces that remain on hc

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- tob hc <anything> (including tob hc -- --help) exits 1 with one plain refusal line on stderr naming tob agent / tob task / tob harness run; stdout stays empty and the hc binary is never invoked (real-binary test against a fake hc that records its argv). hc no longer renders in tob --help and the registered-surface help list no longer carries it. tob guide models teaches the native verbs and no longer teaches tob hc run. README.md, docs/AGENTS.md, docs/MODELS.md, docs/DESIGN-harness-layer.md, docs/DESIGN-party-layer.md and herdr-templates/glm53-orchestrator.md no longer teach tob hc. The internal hc consumers (HerdrHarness, AgentsLive, PartyDps, Dashboard via HcClient) are untouched and their existing tests pass. Full swift test suite green, fledge run lint clean, and the registered chough case TC-core-hc-passthrough-retired runs green.

## No-spec Rationale

Not applicable
