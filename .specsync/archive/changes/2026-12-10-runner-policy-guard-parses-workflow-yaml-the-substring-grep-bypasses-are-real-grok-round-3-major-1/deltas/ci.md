# Delta - ci

## Modified

### REQUIREMENT REQ-ci-1

Enforced by CI, not prose: a dedicated guard job SHALL fail when the
repository is public while any workflow names a self-hosted runner, and —
while the repository is private — SHALL fail when any job in any workflow
runs on a GitHub-hosted runner (the 2026-12-09 Actions-budget exhaustion
proved that hosted builds on a private repo burn paid minutes for nothing:
Leif switched all tob CI back to the self-hosted runner). The two-phase
policy is unchanged: self-hosted while private, hosted-only at the
visibility switch; the guard enforces both phases.

The guard's checks SHALL be YAML-real, not substring greps (Grok round-3
MAJOR 1: quoted block lists, `labels:` strings, folded scalars, matrix
expressions, `.yaml` extensions, `if: false` decoy jobs and same-line
comments all defeated the greps while the guard passed). The guard SHALL
parse every workflow file (`.yml` and `.yaml`) and inspect each job's
resolved `runs-on`; a `runs-on` it cannot resolve to concrete labels
(matrix expressions, interpolations) SHALL fail closed, and so SHALL an
unparsable file or a missing parser.

Acceptance Criteria:

- The guard job runs on the self-hosted runner (never a hosted runner, which
  the exhausted budget refuses to start) on every push and pull_request.
- With the repository private and ANY job in ANY workflow on a hosted runner
  (scalar, list, quoted, or folded form; any hosted name), the job fails —
  verified in-tree against the constructed bypass shapes.
- With the repository public and any self-hosted runs-on present in any
  form, the job fails.
- All workflows that build, test, label or release name the self-hosted
  runner while the repository is private.
- A `runs-on` the guard cannot resolve, an unparsable workflow file, or a
  missing parser fails the guard (fail-closed, never fail-open).