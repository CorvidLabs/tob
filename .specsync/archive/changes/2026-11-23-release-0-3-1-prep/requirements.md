---
change: release-0-3-1-prep
artifact: requirements
---

# Requirements

Version text changes are carried by the core and package deltas (REQ-core-1, REQ-pkg-5).
The image module's requirement text does not change: no requirement pins the default
subcommand, and the spec frontmatter edit is made directly (see the image delta). This
artifact records the observable outcomes the change is accountable for:

- Unscoped `specsync check` exits 0: no `Source file has duplicate spec ownership`
  failures for `Sources/TobKit/TobKit.swift` or `Sources/tob/Tob.swift`.
- `tob image <unknown-word>` exits non-zero with a usage error and queues nothing.
- `tob --version` prints `0.3.1`; `tob env` prints `TobKit v0.3.1`.
- `CHANGELOG.md` and `README.md` state 0.3.1.
- `swift test` passes with the updated tests.