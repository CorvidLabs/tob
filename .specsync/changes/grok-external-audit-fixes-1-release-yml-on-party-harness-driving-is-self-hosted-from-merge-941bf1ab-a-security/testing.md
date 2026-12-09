---
change: grok-external-audit-fixes-1-release-yml-on-party-harness-driving-is-self-hosted-from-merge-941bf1ab-a-security
artifact: testing
---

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

