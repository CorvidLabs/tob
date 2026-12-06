# Lesson bundle: onboard-providers-template-carries-the-base-url-the-strict-registry-requires

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Onboard-providers-template-carries-the-base-url-the-strict-registry-requires
- **Kind**: BugFix
- **Specs**: core
- **Paths**: Sources/tob/Onboard.swift, Tests/TobKitTests/OnboardTests.swift
- **Acceptance**: writing the onboard providers template to a temp home loads through the strict ProviderRegistry and every template seat resolves; the template carries base_url and api_key_ref; the existing-providers never-overwrite rule still holds

## Evidence

- Verification commit: `a4beab8d2168d7858667362a5d51d5162c68647e`
- Base commit: `0d51954f1530d78c72b73fff65166a0e35976e1e`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

The seat-env change's archived record pinned its evidence to the pre-template-fix
code. corvid-agent's review found the onboard providers template wrote a profile
without base_url, which the strict ProviderRegistry.load refuses — so a fresh
`tob onboard` roster would not resolve. The fix (providers template carries
base_url + api_key_ref, with a load test) landed after that archive finalized,
so it ships as this own small change.

## From the change's testing.md

# Testing

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-25 | OnboardTests.testOnboardTemplatesResolveThroughProviderRegistryLoad: templates → ProviderRegistry.load → every roster seat resolves (0 failures); never-overwrite test green | pass |

Commands: swift test --filter OnboardTests (22/0), full suite 524/1/0 at 482e006, lint clean.

## Where these lessons go

- `specs/core/context.md`
