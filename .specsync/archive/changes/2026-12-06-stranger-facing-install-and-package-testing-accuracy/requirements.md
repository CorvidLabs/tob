# Requirements

## Modified

### REQ-package-3 (specs/package/requirements.md)

Renamed from REQ-pkg-3 and amended: the exact-tag/HTTPS SHALL covers external
dependencies; the in-repo path package `Packages/RuneCore` is part of tob's own
source and is declared as `.package(path: "Packages/RuneCore")`.

Acceptance Criteria:
- `rg '\.package\(' Package.swift` shows only HTTPS-URL + `exact:` entries plus the one in-repo `.package(path: "Packages/RuneCore")`.
- testing.md's manual QA and REQ-package-3 coverage line match the manifest.

### REQ-pkg-1 surface: README install section (docs; no spec requirement governs the README install text)

The README install section states the repository is private today, building
from source works now, and the one-line curl install works once the repository
is public. No claim that the repo is already public.

Acceptance Criteria:
- README contains no "The repo is public" claim.
- The curl line is still present and labeled as working after the repository is public.
