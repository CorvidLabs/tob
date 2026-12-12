---
spec: ci.spec.md
---

# CI — requirements

Requirements for the repository's GitHub Actions workflows and release installer.

### REQ-ci-1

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

### REQ-ci-2

CI SHALL fail on every push and pull request where a Swift source file exceeds
800 lines or a function exceeds cyclomatic complexity 15, as counted by
`tools/lint_limits.py`. The five files known to breach the
ceiling at the gate's adoption (Tob.swift, ComfyUI.swift, Character.swift,
RuneParsers.swift, RuneSession.swift) are allowlisted by name and line count
in the tool; a breach not on the allowlist fails CI, and an allowlisted file
that shrinks under the ceiling produces a warning naming the removable entry.
`docs/DEVELOPERS.md` documents both ceilings and the allowlist's purpose.

#### Acceptance Criteria

- `python3 tools/lint_limits.py` exits 0 on the repository as it stands at the
  gate's adoption, with the five allowlisted breaches reported as warnings.
- A source file not on the allowlist that crosses either ceiling makes the
  tool exit non-zero, and the CI lint step fails.
- An allowlisted file that grows past its pinned line count makes the tool
  exit non-zero.
- An allowlisted file that shrinks under the ceiling produces a warning naming
  the removable entry.
- The CI lint step on PR #75 runs green; the full test suite remains 484/0.

### REQ-ci-3

The release workflow SHALL create the release object for the pushed tag when
it does not exist, then attach the tarball and checksum; a tag push alone
SHALL publish the release, and the attach step SHALL NOT fail with "release
not found" when the object is absent (the v0.6.0 run failed exactly there).

Acceptance Criteria:

- With no pre-existing release object, the workflow creates it and uploads
  both assets (rg-verified step logic; the v0.6.0 path was exercised live:
  hand-created object + re-run uploaded both assets).
- With the object present, the upload proceeds unchanged.

