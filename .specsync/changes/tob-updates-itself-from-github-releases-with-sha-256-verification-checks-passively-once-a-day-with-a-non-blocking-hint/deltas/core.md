## Added

### REQUIREMENT REQ-core-cli-update-1

tob SHALL update itself from GitHub releases: `tob update` SHALL fetch the latest
release, download the release asset for the running platform, verify its SHA-256
against the release's published checksum, and install into the user's local bin
directory (the install.sh logic), replacing the binary only after verification
succeeds. Network use SHALL be explicit only: offline or unreachable GitHub exits
non-zero with a plain message naming the failure, with no silent retries, and
never touches oMLX. The passive release awareness SHALL read a cached daily stamp
(absent or stale means one bounded-timeout network check), SHALL render a
non-blocking hint on `tob --version` and `tob status` only when a newer release
exists, and SHALL stay silent when current or offline. The in-binary experience
SHALL carry the chough-first workflow: `tob guide chough` and `tob onboard` teach
the session-first intent rule so a machine with only the CLI installed learns the
cycle from the binary.

#### Acceptance Criteria

- AC1: `tob update` fetches, downloads, verifies SHA-256, and installs into the
  user's local bin, replacing the binary only after verification succeeds.
- AC2: explicit network only — offline or unreachable GitHub exits non-zero with
  a plain message; no silent retries; never touches oMLX or admin endpoints.
- AC3: the passive check reads a cached daily stamp, renders a non-blocking hint
  only when a newer release exists, and is silent when current or offline; the
  check is bounded and never blocks the command path unboundedly.
- AC4: `tob guide chough` and `tob onboard` teach the session-first intent rule.
- AC5: behavior beyond the new surface is unchanged (same JSON keys/fields, same
  exit codes for existing commands); the full test suite passes.

#### Source

Criterion TOB-19 (hi/tob.md): Leif, 2026-12-11 — tob ships as the CLI alone on a
stranger's machine; it needs an update path and version awareness. Build shape
(SHA-256 verify, cached never-blocking hint, guide/onboard carrying the
session-first rule) is quest q-19.