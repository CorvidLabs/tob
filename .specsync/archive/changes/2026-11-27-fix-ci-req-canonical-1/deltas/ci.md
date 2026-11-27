# Delta — ci

fix-ci-req-canonical-1: remove the unapproved REQ-ci-1 paraphrase.

## Removed

### REQUIREMENT REQ-ci-1

The paraphrase definition — the FIRST REQ-ci-1 block in
specs/ci/requirements.md, headed "## REQ-ci-1: no stranger-authored code on a
self-hosted runner" (unconditional post-switch wording; its checksum clause
"the release job SHALL run on a hosted runner and publish a SHA-256 checksum
beside every release asset" was dropped relative to the approved text) — is
removed on purpose (Astra r8 F0). The SECOND REQ-ci-1 block — the approved
two-phase contract, byte-identical to the archived ci-two-phase-1 delta —
stays unchanged and is the module's one REQ-ci-1 definition.

Acceptance Criteria:

- specs/ci/requirements.md contains exactly one REQ-ci-1 definition: the
  approved two-phase contract, byte-matching
  .specsync/archive/changes/2026-11-27-ci-two-phase-1/deltas/ci.md.

## Modified

### SPEC SECTION Behavioral Examples

- Added: a reader of specs/ci/requirements.md finds exactly one REQ-ci-1 — the
  two-phase contract. Any second REQ heading for the same id is a defect (a
  paraphrase once materialized as an append, leaving two contradictory
  definitions; caught by Astra r8 F0).
