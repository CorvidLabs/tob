---
change: create-the-release-object-in-the-release-workflow-when-missing-then-upload-the-assets
artifact: requirements
---

# Requirements

### REQ-ci-3 — a tag push alone publishes

The release workflow SHALL create the release object for the pushed tag when
it does not exist, then attach the tarball and checksum; it SHALL NOT fail
with "release not found" when the object is absent.

Acceptance Criteria:

- With no pre-existing release object, the workflow creates it and uploads
  both assets (rg-verified step logic; exercised live on v0.6.0 after the
  hand-created object + re-run).
- With the object present, the upload proceeds unchanged.
