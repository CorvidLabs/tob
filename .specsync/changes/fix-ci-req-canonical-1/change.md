---
id: fix-ci-req-canonical-1
state: implementing
type: feature
base_commit: bd18eb57a27db4050319d161e644dd4b0cecd815
---

# Fix-ci-req-canonical-1

## Intent

fix-ci-req-canonical-1

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- specs/ci/requirements.md contains exactly ONE REQ-ci-1 definition — the two-phase contract materialized verbatim from the approved ci-two-phase-1 delta (Astra r8 F0: the unapproved paraphrase with a dropped checksum clause is removed). release.yml + chough-labels.yml header comments state the PRE-switch reality honestly and name the post-switch flip (Astra r8 F1: no more present-tense assertions above pre-switch code). YAML parses.

## No-spec Rationale

Not applicable
