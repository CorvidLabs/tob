---
id: create-the-release-object-in-the-release-workflow-when-missing-then-upload-the-assets
state: verifying
type: bug_fix
base_commit: 360da47701d10c37ed5bc9e018798dd51763f3c5
---

# Create-the-release-object-in-the-release-workflow-when-missing-then-upload-the-assets

## Intent

create-the-release-object-in-the-release-workflow-when-missing-then-upload-the-assets

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- A tag push alone publishes: with no pre-existing release object, the workflow creates it, then uploads the tarball + checksum; with one present, upload only (rg-verified step logic)

## No-spec Rationale

The v0.6.0 release run failed at 'Attach to the release' (gh release upload: release not found) because the workflow assumes the release object pre-exists; create it when missing so a tag push alone publishes
