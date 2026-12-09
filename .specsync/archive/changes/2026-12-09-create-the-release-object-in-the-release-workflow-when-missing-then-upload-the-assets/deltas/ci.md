# Delta - ci

## Added

### REQUIREMENT REQ-ci-3

The release workflow SHALL create the release object for the pushed tag when
it does not exist, then attach the tarball and checksum; a tag push alone
SHALL publish the release, and the attach step SHALL NOT fail with "release
not found" when the object is absent (the v0.6.0 run failed exactly there).

Acceptance Criteria:

- With no pre-existing release object, the workflow creates it and uploads
  both assets (rg-verified step logic; the v0.6.0 path was exercised live:
  hand-created object + re-run uploaded both assets).
- With the object present, the upload proceeds unchanged.
