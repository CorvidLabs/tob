# Delta - ci

## Modified

### REQUIREMENT REQ-ci-1

Enforced by CI, not prose: a dedicated guard job SHALL fail when the
repository is public while any workflow names a self-hosted runner, and —
while the repository is private — SHALL fail when any job in any workflow
runs on a GitHub-hosted runner. The two-phase policy is unchanged;
the guard enforces both phases.

The guard's checks SHALL be YAML-real, not substring greps. The guard SHALL
parse every workflow file (`.yml` and `.yaml`) and inspect each job's
resolved `runs-on`; a `runs-on` it cannot resolve to concrete labels SHALL
fail closed, and so SHALL an unparsable file or a missing parser. A
reusable-workflow call whose callee is OUTSIDE the scanned workflows
directory (an `owner/repo/path@ref` remote call) SHALL also fail closed in
both phases: the caller's real runner is unknown and a self-hosted job can
hide in the remote callee (Grok round-4 MAJOR A). A local `./` call names a
file inside the scanned tree and is checked on its own.

Acceptance Criteria:

- The guard job runs on the self-hosted runner on every push and pull_request.
- With the repository private and ANY job in ANY workflow on a hosted runner
  (any form), the job fails — verified in-tree against the fixtures.
- With the repository public and any self-hosted runs-on present in any
  form, the job fails.
- A remote reusable-workflow call fails the guard in both phases; a local
  `./` call passes with its callee checked.
- A `runs-on` the guard cannot resolve, an unparsable workflow file, or a
  missing parser fails the guard (fail-closed, never fail-open).
