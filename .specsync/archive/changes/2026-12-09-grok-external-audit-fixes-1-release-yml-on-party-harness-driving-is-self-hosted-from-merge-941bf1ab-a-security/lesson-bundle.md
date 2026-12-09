# Lesson bundle: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Grok external-audit fixes: (1) release.yml on party-harness-driving is self-hosted from merge 941bf1ab — a security regression; restore macos-15; (2) add a hosted-runner CI guard that fails if release.yml is not macos-15 or if the repo is public and any workflow says self-hosted; (3) daemon rune socket hardening — serve() continues when getpeereid fails and chmod(0600) result is ignored; real second-process persistence test; (4) approval binding — a quote binds to one change digest, scope words cannot close review, raw swift test summary+SHA+exit stored with the change; (5) one-writer-per-checkout — launcher refuses a cwd held by another live agent
- **Kind**: Operations
- **Specs**: core, ci
- **Paths**: .github/workflows/release.yml, .github/workflows/ci.yml, Sources/TobKit/DaemonRune.swift, Tests/TobKitTests/PartyHarnessTests.swift, Sources/tob/Commands/Harness.swift, Tests/TobKitTests/HarnessFakeHcTests.swift, specs/ci/requirements.md, specs/ci/history, docs/DEVELOPERS.md
- **Acceptance**: 1) release.yml selects macos-15 on this branch and main (rg verified) and the workflow comment matches. 2) A new hosted-runner CI guard job fails when release.yml deviates from macos-15 or when the repository is public while any workflow names self-hosted (pinned by a test or explicit rg check in the workflow). 3) DaemonRune.serve closes the connection when getpeereid fails; chmod failure is thrown, not ignored; a second-process persistence test exists (spawn in one process, status/read in another). 4) The approval-binding rules are recorded as requirements in the change that lands them (specsync/chough layer) — quote binds one digest, scope-words cannot close review, swift test summary+SHA+exit stored in verification. 5) tob harness run refuses a cwd whose git directory is held by another live agent (one-writer rule), with a test. 6) Full swift test suite green; lint clean; real tob.toml md5 unchanged.

## Evidence

- Verification commit: `9b2743e4452aa71a5ac38035694db5b8d3d81c47`
- Base commit: `8e1d1e1024668c28ce87b971cbc27b0a061f40be`
- Verified by: `specsync check --spec ci --spec core --spec daemon`

## From the change's context.md

# Context

Leif took an external audit from Grok (2026-12-07) on the day's work. Every
claim was verified against the tree before acting; the confirmed findings:
(1) merge 941bf1ab left release.yml self-hosted on party-harness-driving —
a security regression the commit message claimed was fixed; (2) verification
artifacts carry file manifests, not test output; (3) the daemon persistence
test is single-process and the socket serves on getpeereid failure; (4)
approval records reuse one quote across contradictory changes and cite scope
words as ship words; (5) two agents sharing one checkout wiped a worker's
files twice. Leif approved the full five-part fix plan ("I approve go").

## Lesson (2026-12-09, this session)

Two approved changes modifying the same requirement block each other at
`specsync change check`: a dependency ordering demands the first change be
accepted (shipped) before the second can check, and a text-rebase of one
delta into a union does not clear the semantic conflict while both changes
stay active. Lesson for this module: land same-requirement changes
back-to-back in one sequence — approve, implement, check, ship the first
before approving the second — or fold both into one change at intent time.

## From the change's design.md

# Design

- Guard job: hosted runner, shell step greps release.yml for `macos-15`
  (fail otherwise) and, when `github.event.repository.private == false`,
  greps all workflows for `self-hosted` (fail if found).
- One-writer: `tob harness run` writes `.git/tob-writer-<pid>` with boot-id +
  timestamp and scans for live holders (pid alive + same boot) before
  spawning; refusal names the holder's pid/cwd. Stale entries are removed.
- Daemon socket: serve() returns on getpeereid != 0-success (any failure
  closes); chmod failure aborts the bind with a plain error.
- Persistence test: XCTest spawns `swift run tob daemon rune status` (or a
  tiny helper executable) as a second process against the test daemon.

## From the change's testing.md

# Testing

- rg: release.yml macos-15; guard job present in ci.yml on a hosted runner.
- Unit tests: getpeereid-failure closes; chmod failure refuses the bind;
  one-writer refusal names the holder.
- Second-process persistence test: spawn in one process, status in another.
- Full swift test suite green; lint clean.
- Requirement evidence: raw swift test summary line + commit SHA + exit code
  recorded here (the standard the audit demands).

## G6 evidence (recorded 2026-12-09)

- Command: `swift test` (full suite, unfiltered) in this checkout, branch
  `party-harness-driving`, with the G3/G5 working-tree changes applied.
- Raw summary line: `Executed 593 tests, with 1 test skipped and 0 failures
  (0 unexpected) in 120.858 (120.901) seconds`
- Exit code: 0
- Base commit SHA: `094a4c21e064532d562256afe87d924732e9b757` (working tree
  uncommitted on top; this evidence describes that tree, recorded per
  REQ-core-58).
- Skip: the one designed live-onboard skip (permission-dialog gate),
  pre-existing machine state.
- Lint: `python3 tools/lint_limits.py` → `lint: clean — every file under 800
  lines, every function at complexity 15 or under` (exit 0).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-1 | `rg -n "macos-15|self-hosted" .github/workflows/release.yml .github/workflows/ci.yml` shows release.yml pinned to macos-15 and the guard job (jobs.guard) failing non-macos-15 / public+self-hosted; jobs.guard documented in specs/ci/ci.spec.md. Guard logic reviewed in-tree at `aca2b4e7cce12de3c55252cbcb11e3c949dda1bd`. |
| REQ-core-57 | REQ-core-57 (approval binding) is landed as spec text; its enforcement lives in Chough gate records (chough, not tob code) — this change's own approval record demonstrates the binding: change id + approved digests + Leif's verbatim words + place + recorder. Recorded-evidence inspection at the ship gate. |
| REQ-core-58 | Full-suite evidence row below: raw summary line `Executed 595 tests, with 1 test skipped and 0 failures (0 unexpected) in 121.207 (121.251) seconds`, exit code 0, SHA at recording, command `swift test` (unfiltered). |

## Where these lessons go

- `specs/core/context.md`
- `specs/ci/context.md`
