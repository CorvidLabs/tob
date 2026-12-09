# Delta - ci

## Modified

### REQUIREMENT REQ-ci-1

Enforced by CI, not prose: a dedicated guard job SHALL fail when the
repository is public while any workflow names a self-hosted runner, and —
while the repository is private — SHALL fail when `release.yml` runs on a
GitHub-hosted runner (the 2026-12-09 Actions-budget exhaustion proved that
hosted release builds on a private repo burn paid minutes for nothing: Leif
switched all tob CI back to the self-hosted runner). The two-phase policy is
unchanged: self-hosted while private, hosted-only at the visibility switch;
the guard enforces both phases.

Acceptance Criteria:

- The guard job runs on the self-hosted runner (never a hosted runner, which
  the exhausted budget refuses to start) on every push and pull_request.
- With the repository private and `release.yml` on a hosted runner, the job
  fails (rg-in-workflow logic, verified in-tree).
- With the repository public and any self-hosted runs-on present, the job
  fails.
- All workflows that build, test, label or release name the self-hosted
  runner while the repository is private.