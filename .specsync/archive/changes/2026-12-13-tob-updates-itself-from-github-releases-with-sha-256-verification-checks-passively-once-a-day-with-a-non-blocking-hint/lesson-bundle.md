# Lesson bundle: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Tob updates itself from GitHub releases with SHA-256 verification, checks passively once a day with a non-blocking hint, and the in-binary guide and onboard carry the chough-first workflow so a CLI-only machine learns the cycle
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/tob/Tob.swift, Sources/TobKit/SelfUpdate.swift, Tests/TobKitTests/SelfUpdateTests.swift, scripts/install.sh
- **Acceptance**: AC1: tob update fetches the latest GitHub release (api releases/latest), downloads the release asset for the running platform, verifies its SHA-256 against the release's checksum, and installs into the user's local bin directory (the install.sh logic), replacing the binary only after verification succeeds. AC2: explicit network only — offline or GitHub-unreachable exits non-zero with a plain message naming the failure; no silent retries; never touches oMLX or admin endpoints. AC3: the passive check reads a cached daily stamp (absent/stale = one network check), renders a non-blocking hint on tob --version / tob status when a newer release exists, and is silent when current or offline; the check never blocks the command path by more than a bounded timeout. AC4: tob guide chough and tob onboard teach the session-first intent rule (chough init/session first, hi captures inside the session); a CLI-only machine learns the cycle from the binary. AC5: behavior beyond the new surface is unchanged (same JSON keys/fields, same exit codes for existing commands); the full suite passes.

## Evidence

- Verification commit: `53501e27bf79296247bc343665c99845e66b71c6`
- Base commit: `a74ca448fdf7f93ad04d7a53fe759140ec347ffb`
- Verified by: `specsync check --spec ci --spec core`

## From the change's context.md

# Context

# Context

q-19 completes criterion TOB-19 (Leif, 2026-12-11): tob ships as the CLI alone on a
stranger's machine; it needs an update path and version awareness. The repo already
has scripts/install.sh (the install logic tob update should mirror), the version
single-constant pin (TobKit.version, core.version-constant cases), and the raw
HTTP transport from the latency arc (Sources/TobKit/RawHTTP.swift — plain-http
GET; GitHub API is https, so URLSession stays for it). The prior capture was
orphaned by the checkout-reset bug family (2026-12-12-silent-push-failure) and
re-added under the permanent ID. Constraints: explicit network only, plain
failures, never touch oMLX, secrets never printed.

## From the change's testing.md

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

## Review round 1 evidence (2026-12-13, code commit `41d8d24`)

Red first: 11 pins added/adjusted against the pre-fix behavior and seen
failing at runtime (`swift test --filter SelfUpdateTests` — B1 directory
member, symlink member, non-Mach-O payload, `tob.prev` retention; M1 tag-pinned
routes on the happy path, checksum mismatch and offline tests; M2 downgrade
refusal and `--force`; M4 seam refusal ×2 hosts; N1 prerelease compare), then
implemented.

After the fix, the same filter: 24 executed, 0 failures, exit 0. Full suite:
`swift test` — 840 executed, 0 failures, 1 skipped (the pre-existing Darwin-only
RawHTTP fixture skip), exit 0 (~166s). Lint: `python3 tools/lint_limits.py`
exit 0.

Real path at `41d8d24` (built binary, real GitHub API): up-to-date `tob
update` refuses — "no update: tob 0.6.0 is at or ahead of the latest release
(0.6.0) — an update must be strictly newer (re-run with --force for an
intentional downgrade)", exit 1, nothing installed; `TOB_UPDATE_API_BASE=https://evil.example`
refused — "configuration refused: TOB_UPDATE_API_BASE is the test seam and
accepts loopback http(s) URLs only (127.0.0.1, localhost, ::1) — got
https://evil.example", exit 1; offline loopback seam prints "tob update:
TOB_UPDATE_API_BASE test override active — installing from a non-GitHub source
(http://127.0.0.1:1)" then the plain network failure, exit 1, no fake-bin
directories created; `tob --version` → 0.6.0, exit 0, silent (fresh stamp, no
network call).

Verification record (M5): session evidence entries `2026-12-13-req-core-cli-update-1-q-19-review-round-1-*`
(product-test, structural, installation-observation) name the real suite runs
at `41d8d24` in `.chough/sessions/2026-12-13-tob19-cli-selfupdate/evidence/`
(session-local per `.gitignore`; readable via `chough`).

Record honesty (M3): the approval record's `affected_paths` still declares the
round-1 set; a worker edit of `state.json` was proven to invalidate the
definition approval (`approval_valid false`, evidence add refused
`native-approval-invalid`) and was reverted — the corrected five-file list is
in `tasks.md` for the orchestrator/Leif's scope-correction flow. The reviewer
(readonly) did not run the suite or a live `tob update`; the rows above are
from commands this worker ran at `41d8d24`.

## Review round 2 evidence (2026-12-13, glm53 PASS + three minors)

Red first: 3 pins seen failing at runtime against the pre-fix behavior —
wrong-arch (x86_64 cputype) installed instead of refusing, the raw
`NSCocoaErrorDomain Code=513` escaped the unwrapped staging copy, and the
bad-seam passive hint path was silent — then implemented.

After the fix: `swift test --filter SelfUpdateTests` — 29 executed, 0
failures, exit 0. Full suite: `swift test` — 845 executed, 0 failures, 1
skipped (the pre-existing Darwin-only RawHTTP fixture skip), exit 0. Lint:
`python3 tools/lint_limits.py` exit 0.

Real path: `TOB_UPDATE_API_BASE=https://evil.example tob --version` →
"tob: update hint disabled — configuration refused: TOB_UPDATE_API_BASE is
the test seam and accepts loopback http(s) URLs only (127.0.0.1, localhost,
::1) — got https://evil.example" on stderr, `0.6.0` on stdout, exit 0 (the
hint stays non-blocking; stdout stays parseable); a valid loopback seam
offline stays silent (no note).

Note for the record: `removeItem` is recursive, so a stale non-empty
`tob.prev` directory is cleared by the retention step (self-healing, not a
failure); the mapped-refusal pin uses a read-only install directory instead.

## Where these lessons go

- `specs/core/context.md`
