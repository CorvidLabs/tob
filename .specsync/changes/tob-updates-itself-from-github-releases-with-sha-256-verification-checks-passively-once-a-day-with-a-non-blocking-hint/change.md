---
id: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
state: verifying
type: feature
base_commit: a74ca448fdf7f93ad04d7a53fe759140ec347ffb
---

# Tob updates itself from GitHub releases with SHA-256 verification, checks passively once a day with a non-blocking hint, and the in-binary guide and onboard carry the chough-first workflow so a CLI-only machine learns the cycle

## Intent

tob updates itself from GitHub releases with SHA-256 verification, checks passively once a day with a non-blocking hint, and the in-binary guide and onboard carry the chough-first workflow so a CLI-only machine learns the cycle

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- AC1: tob update fetches the latest GitHub release (api releases/latest), downloads the release asset for the running platform, verifies its SHA-256 against the release's checksum, and installs into the user's local bin directory (the install.sh logic), replacing the binary only after verification succeeds. AC2: explicit network only — offline or GitHub-unreachable exits non-zero with a plain message naming the failure; no silent retries; never touches oMLX or admin endpoints. AC3: the passive check reads a cached daily stamp (absent/stale = one network check), renders a non-blocking hint on tob --version / tob status when a newer release exists, and is silent when current or offline; the check never blocks the command path by more than a bounded timeout. AC4: tob guide chough and tob onboard teach the session-first intent rule (chough init/session first, hi captures inside the session); a CLI-only machine learns the cycle from the binary. AC5: behavior beyond the new surface is unchanged (same JSON keys/fields, same exit codes for existing commands); the full suite passes.

## No-spec Rationale

Not applicable
