## Added

### REQUIREMENT REQ-core-cli-latency-1

The CLI's representative commands SHALL run at the machine's floor with no avoidable
subprocess, network, or framework-startup cost: the oMLX service probe SHALL use
`launchctl print` (label `sh.brew.omlx` under the caller's GUI domain, fallback label
`homebrew.mxcl.omlx`; the `brew services list` path survives only for non-Darwin hosts),
the `omlx status` gathers (API key, service state, cache info, HTTP calls) SHALL run
concurrently rather than sequentially, plain-http oMLX calls SHALL go through the raw
POSIX-socket transport (`Sources/TobKit/RawHTTP.swift`) with EINTR-safe retries and
honest throws while https keeps URLSession, and behavior SHALL stay byte-identical:
same JSON keys and fields, same pretty output, same exit codes, same error messages.

#### Acceptance Criteria

- AC1: `omlx status` probes the service with `launchctl print` and never spawns
  `brew services list` on macOS.
- AC2: the `omlx status` gathers run concurrently, not sequentially.
- AC3: plain-http oMLX calls use the raw POSIX-socket transport with EINTR-safe
  retries and honest throws; https still uses URLSession; 401 passthrough and
  header/query propagation preserved.
- AC4: behavior is byte-identical — same JSON keys and fields, same pretty output,
  same exit codes, same error messages — and the full test suite passes.
- AC5: in a quiet window on the reference machine, the four-command suite
  (`--help`, `guide models`, `vault path`, `omlx status --json`) measures at most
  55ms sum-of-per-command-mins (RUNS=31); the delivered arc measured 47.8ms,
  down from the 861ms first baseline.

#### Source

Leif's autoresearch mission for the CLI latency arc (the session's `.auto/prompt.md`
objective), converged 2026-12-12 at 47.8ms suite_ms (−94.4%); Leif ruled the same day,
in pi chat: "Bring through Chough" (settle the directly-committed arc through the
Chough/SpecSync lifecycle) and "Neither — close it" (dep-pin rule and keychain ACL
stay; the two remaining measured levers are deferred, not authorized). Captured as
criterion TOB-23 in hi/tob.md.