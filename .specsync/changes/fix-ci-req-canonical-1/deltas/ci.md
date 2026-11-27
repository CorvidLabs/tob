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

### SPEC SECTION Change Log

- 2026-11-27 | fix-ci-req-canonical-1 | REQ-ci-1 collapsed to its one approved
  definition: the unapproved paraphrase (unconditional post-switch wording,
  checksum clause dropped, never materialized from an approved delta) removed
  per Astra r8 F0. The two-phase contract is the binding text.
