---
id: ci-two-phase-1
state: implementing
type: feature
base_commit: d03f9745b0ea83b2d62fd2d291d90e3beba43ea0
---

# Ci-two-phase-1

## Intent

ci-two-phase-1

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- REQ-ci-1 states the two-phase contract verbatim: pre-switch (private repo) pull_request jobs MAY run self-hosted with the flip instructions embedded in each workflow; post-switch every pull_request job and the release job run ephemeral hosted runners, the flip landing in the same change as the visibility switch. Checksums, SHA pins, no pull_request_target/workflow_run, persist-credentials hold in BOTH phases. Workflows match the phase they claim.

## No-spec Rationale

Not applicable
