# Lesson bundle: runner-policy-guard-parses-workflow-yaml-the-substring-grep-bypasses-are-real-grok-round-3-major-1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Runner-policy-guard-parses-workflow-yaml-the-substring-grep-bypasses-are-real-grok-round-3-major-1
- **Kind**: BugFix
- **Specs**: ci
- **Paths**: .github/workflows/ci.yml,.github/workflows/release.yml,scripts/runner-policy.py,specs/ci/ci.spec.md
- **Acceptance**: All round-3 bypass shapes (quoted block list, folded scalar, matrix flow, .yaml, hosted job while private) fail the guard; current tree passes private / fails public with jobs named; unresolvable runs-on and missing parser fail closed

## Evidence

- Verification commit: `4c28ef6325d135afddc90808c46dea6e43095e70`
- Base commit: `eb8184f46cf1ba72b82754cec412637237d29544`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

Grok dogfood round 3 (v0.6.0 report, MAJOR 1): the runner-policy guard's
substring greps pass workflow trees that violate both phases of the REQ-ci-1
two-phase policy — quoted block lists, labels strings, folded scalars, matrix
expressions, .yaml extensions, if:false decoy jobs, same-line comments, and
hosted jobs in ci.yml while private (the private step only ever looked at
release.yml). Leif directed the fix ("why would we wanna pause??", pi chat
2026-12-10). The guard is now a YAML-real parser (scripts/runner-policy.py,
PyYAML on the runner, fail-closed on anything unresolvable).

## From the change's testing.md

# Testing

- Bypass shapes replayed in /tmp/grok-bypass: b7 quoted block list (public),
  b10 folded scalar (public), b11 matrix flow (public, fail-closed),
  b4 hosted ci.yml job (private), b9 .yaml glob — ALL exit 1.
- Current tree: private phase passes (3 files); public phase correctly fails
  (we are self-hosted while private) with every self-hosted job named.
- Full swift test suite green; lint clean.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-1 | In-tree at `eb8184f46cf1ba72b82754cec412637237d29544`: private phase passes on the real tree; public phase fails naming archive/guard/build/release jobs; all five constructed bypass trees exit 1; unresolvable matrix runs-on fails closed (b11). Guard steps call `python3 scripts/runner-policy.py --phase <phase>`. |

## Verification evidence (recorded 2026-12-10)

- Command: `swift test` (full suite, unfiltered).
- Raw summary line: `Executed 654 tests, with 1 test skipped and 0 failures
  (0 unexpected) in 132.139 (132.185) seconds`
- Exit code: 0
- Commit SHA at recording: `eb8184f46cf1ba72b82754cec412637237d29544`
- Lint: `python3 tools/lint_limits.py` → clean (exit 0).

## Where these lessons go

- `specs/ci/context.md`
