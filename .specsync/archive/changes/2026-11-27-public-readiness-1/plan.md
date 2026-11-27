# Plan

## Approach
One change: portable resolution + scanning in TobKit/Tob, HTTPS deps, ci module
with REQ-ci-1, hardened workflows, installer checksums, doc drift fixes, README
opening, LICENSE, hi amendment.

## Out of scope
Visibility switch (Leif's alone); repo settings (approval-for-contributors,
runner decommission — Leif's); tag signing + attest-build-provenance (follow-up);
Tob.swift split (lower priority); gitleaks CI integration (follow-up).

## Steps
1. TobKit resolvers; 2. project scan; 3. HTTPS + LICENSE; 4. specs/ci + REQ-ci-1;
5. workflows; 6. installer; 7. docs; 8. verify (build/test/check/real-path).

## Risks
- Hosted-runner CI cost on PRs: free for public repos; before the switch, PRs
  are collaborators only.
- The `runs-on` conditional in ci.yml build job: verified by YAML parse + a
  real PR run after merge.

## Constraints consulted
TOB-4 (no secrets in code); Astra r7/public review; Fable public review;
REQ-image-9 fix-19 precedent for file ownership.
