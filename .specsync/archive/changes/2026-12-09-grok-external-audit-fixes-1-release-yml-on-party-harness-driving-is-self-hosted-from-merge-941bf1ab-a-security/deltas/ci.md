# Delta - ci

## Modified

### REQUIREMENT REQ-ci-1

Enforced by CI, not prose: a dedicated job on a GitHub-hosted runner SHALL
fail when `release.yml` does not select `macos-15`, and SHALL fail when the
repository is public while any workflow names a self-hosted runner. The
two-phase policy is unchanged; this adds the enforcement gate the merge
941bf1ab proved necessary (prose did not stop release.yml landing self-hosted
on party-harness-driving).

Acceptance Criteria:

- The guard job runs on a hosted runner on every push and pull_request.
- With release.yml at any non-macos-15 value the job fails (verified once by
  an intentional dry-run or by rg-in-workflow logic).
- With the repository public and any self-hosted runs-on present, the job
  fails.
