---
change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
artifact: testing
---

# Testing

Planned pins (red first): fake release server — happy path installs after a
matching checksum; checksum mismatch refuses and leaves the old binary; offline
exits non-zero with a plain message; daily-stamp logic (fresh = no network call,
stale = one bounded call, newer = hint, current = silent); guide/onboard carry
the session-first rule. Full suite before handoff.

## Evidence (2026-12-13, worker, branch q19-cli-selfupdate)

Red first: `swift build --build-tests` exit 1 with the pins in place and no
implementation (SelfUpdate, SelfUpdateConfig, SelfUpdateError, UpdateCommand,
UpdateHintSurface, Tob.wantsVersionFlag, Onboard.workflowTeaching not in scope).

Green: `swift test --filter SelfUpdateTests` — 17 executed, 0 failures, exit 0.
The 17 pins (Tests/TobKitTests/SelfUpdateTests.swift, localhost fake release
server on an ephemeral loopback port, real tar.gz assets, checksums computed by
python3 hashlib — not the code under test's own digest):

- happy path: release JSON fetched, asset + published checksum downloaded,
  SHA-256 verified, binary installed at mode 755, exactly three requests (no
  silent retries), no staging leftovers (AC1)
- checksum mismatch: `.checksumMismatch(expected:actual:)`, the old binary
  byte-identical afterwards, no staging files (AC1)
- offline: `.network` naming the host, nothing installed (AC2); the command
  surface exits 1 with "tob update: network failure: cannot reach 127.0.0.1…"
  on stderr and clean stdout (AC2)
- command happy path through `UpdateCommand.parse([]).run()`: "Installed tob
  9.9.9 to …" and the verified bytes on disk (AC1)
- platform guard mirrors install.sh: Darwin/arm64 passes; Intel Mac and Linux
  get the build-from-source message (AC1)
- daily stamp: fresh stamp → zero network calls; stale → exactly one bounded
  call and the stamp refreshes to today+latest; newer → `.newer` + the hint
  line; current → `.upToDate` silent; offline → silent and the stamp stays
  stale; malformed/missing stamp → treated as stale, one call (old input stays
  honest) (AC3)
- version comparison: 0.10.0 > 0.9.0 component-wise; equal is not newer (AC3)
- hint emission: stderr only (stdout parseable, the q-6-5 lesson), silent on a
  fresh stamp (AC3)
- `tob guide chough` and `tob onboard` carry the session-first rule: session
  before any hi capture, captures inside the session, `chough checkpoint
  --criterion` binds, `chough next` before the first edit; pinned through the
  real Guide.run and a real Onboard.run against an unreachable doctor (AC4)
- `update` is on the registered surface and root help; the `--version`
  interception is the bare root `--version` only (AC5)

Full suite: `swift test` — 833 executed, 0 failures, 1 skipped (the Darwin-only
RawHTTP fixture skip), exit 0. Lint: `python3 tools/lint_limits.py` exit 0.

Real path (the built binary, not the test bundle): `tob --version` → 0.6.0,
exit 0, silent (latest 0.6.0 = current) and the daily stamp written;
`TOB_UPDATE_API_BASE=http://127.0.0.1:1 TOB_INSTALL_DIR=/tmp/q19-fake-bin tob
update` → plain network failure naming the host, exit 1, nothing installed.
