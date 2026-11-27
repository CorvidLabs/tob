# Lesson bundle: ci-two-phase-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Ci-two-phase-1
- **Kind**: Feature
- **Specs**: ci
- **Paths**: .github/workflows/ci.yml, .github/workflows/release.yml, .github/workflows/chough-labels.yml, specs/ci/requirements.md
- **Acceptance**: REQ-ci-1 states the two-phase contract verbatim: pre-switch (private repo) pull_request jobs MAY run self-hosted with the flip instructions embedded in each workflow; post-switch every pull_request job and the release job run ephemeral hosted runners, the flip landing in the same change as the visibility switch. Checksums, SHA pins, no pull_request_target/workflow_run, persist-credentials hold in BOTH phases. Workflows match the phase they claim.

## Evidence

- Verification commit: `d4041ab65573b86fa415544efb06c5c12714d4ea`
- Base commit: `d03f9745b0ea83b2d62fd2d291d90e3beba43ea0`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

Real CI on tob#51 refuted the first implementation's hosted-first choice: "Actions
budget is preventing further use" — hosted macOS minutes are free only for public
repos. REQ-ci-1 needs the two-phase contract (private: self-hosted allowed with
flip instructions embedded; public: hosted for every pull_request + release job,
flip riding with the visibility switch). Journal: knowledge/journal/2026-11-27-
public-readiness-ci-sequencing.md.

## From the change's design.md

# Design
The two-phase contract in REQ-ci-1.

## From the change's testing.md

# Testing
YAML parse all three workflows (passes); rg: no pull_request_target/workflow_run;
runs-on values match the pre-switch phase; canonical text matches delta after check.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-1 | rg: no pull_request_target/workflow_run in any workflow; runs-on = [self-hosted, macOS] on PR jobs pre-switch, flip instructions present in ci.yml archive job comment + workflow headers; pins = 11bd71901bbe5b1630ceea73d27597364c9af683 + CorvidLabs/spec-sync@3d57fa1; persist-credentials: false on all checkouts; release.yml uploads ${asset}.sha256, install.sh verifies (bash -n); real CI failure tob#51 run 46018167142 motivated the revision (journal entry) |

## Where these lessons go

- `specs/ci/context.md`
