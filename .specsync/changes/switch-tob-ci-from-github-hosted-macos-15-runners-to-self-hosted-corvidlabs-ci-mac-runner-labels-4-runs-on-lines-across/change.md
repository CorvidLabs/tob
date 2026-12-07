---
id: switch-tob-ci-from-github-hosted-macos-15-runners-to-self-hosted-corvidlabs-ci-mac-runner-labels-4-runs-on-lines-across
state: verifying
type: operations
base_commit: 01aa552bf871db70bfda735cc7101bf95ad33301
---

# Switch tob CI from GitHub-hosted macos-15 runners to self-hosted CorvidLabs CI Mac runner labels: 4 runs-on lines across ci.yml, release.yml, chough-labels.yml change to [self-hosted, macOS, corvidlabs-ci]; nothing else changes

## Intent

Switch tob CI from GitHub-hosted macos-15 runners to self-hosted CorvidLabs CI Mac runner labels: 4 runs-on lines across ci.yml, release.yml, chough-labels.yml change to [self-hosted, macOS, corvidlabs-ci]; nothing else changes

## Affected Canonical Specs

- None

## Acceptance Criteria

- grep -rn runs-on .github/workflows/ shows every occurrence as self-hosted with the corvidlabs-ci label and zero macos-15; no other lines in the three workflow files changed (git diff limited to runs-on lines); the next push runs CI on the self-hosted runner

## No-spec Rationale

CI runner selection is build infrastructure, not spec-backed behavior; no requirement text or spec file changes
