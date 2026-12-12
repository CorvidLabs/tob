---
id: the-cli-runs-its-representative-commands-at-the-machine-s-floor-service-probe-via-launchctl-parallel-omlx-status
state: verifying
type: feature
base_commit: 15f6a5ef2159584f6698e651b4739135eaf7308e
---

# The CLI runs its representative commands at the machine's floor: service probe via launchctl, parallel omlx status gathers, raw POSIX HTTP transport for plain http, lazy memoized keychain, with behavior byte-identical

## Intent

The CLI runs its representative commands at the machine's floor: service probe via launchctl, parallel omlx status gathers, raw POSIX HTTP transport for plain http, lazy memoized keychain, with behavior byte-identical

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- AC1: omlx status probes the service with launchctl print (gui/UID/sh.brew.omlx, fallback label homebrew.mxcl.omlx; brew services list kept only on non-Darwin) and never spawns brew services list on macOS. AC2: the omlx status gathers (API key, service state, cache info, HTTP calls) run concurrently, not sequentially. AC3: plain-http oMLX calls go through the raw POSIX-socket transport (Sources/TobKit/RawHTTP.swift) with EINTR-safe retries and honest throws; https still uses URLSession; 401 passthrough and header/query propagation preserved. AC4: behavior is byte-identical: same JSON keys and fields, same pretty output, same exit codes, same error messages; the full test suite passes. AC5: in a quiet window on the reference machine, the four-command suite (help, guide models, vault path, omlx status --json) measures at most 55ms sum-of-per-command-mins (RUNS=31)

## No-spec Rationale

Not applicable
