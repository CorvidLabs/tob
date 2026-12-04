# Lesson bundle: size-and-complexity-lint-gate-fail-ci-on-file-ceilings-past-800-lines-or-cyclomatic-complexity-past-15-with-the-five

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Size and complexity lint gate: fail CI on file ceilings past 800 lines or cyclomatic complexity past 15, with the five known breaches allowlisted until the split batch lands
- **Kind**: Feature
- **Specs**: ci
- **Paths**: specs/ci/ci.spec.md, specs/ci/requirements.md, specs/ci/history/size-and-complexity-lint-gate-fail-ci-on-file-ceilings-past-800-lines-or-cyclomatic-complexity-past-15-with-the-five.md, tools/lint_limits.py, docs/DEVELOPERS.md
- **Acceptance**: python3 tools/lint_limits.py exits 0 on the repo as-is (five breaches allowlisted by name and pinned line count), exits non-zero on any breach not on the allowlist or past its pin, prints a removable-entry warning for an allowlisted file that shrank under 800, and the CI Archive+build+lint runs go green post-archive with the full suite still 484/0.

## Evidence

- Verification commit: `ce66789a4585243d08f780bdf59818e8f0669f6e`
- Base commit: `526018a95ed5204e166e61a76169aeae2c08fd37`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

PR #75 lands the lint gate from the size-complexity-limits branch; its first CI
run failed on the five pre-existing breaches (Tob.swift 3674, ComfyUI 2113,
Character 1331, RuneParsers 1178, RuneSession 868). The ceiling must hold for
new code without blocking the repo on the split batch that has not run yet, so
the gate gets an explicit, count-pinned allowlist that dies entry-by-entry as
files are split.

## From the change's testing.md

# Testing

- Local: `python3 tools/lint_limits.py` exits 0 with the allowlist; a
  synthetic 801-line file fails it (exit 1); an allowlisted entry shrunk under
  800 prints the removable-entry warning.
- CI: the lint step in .github/workflows/ci.yml on PR #75 goes green; the full
  test suite stays 484/0.
- Observed: local lint exit 0 with the allowlist; synthetic breach exit 1
  (LintSyntheticBreach.swift, removed after); grown-past-pin exit 1;
  removable-entry warning. Local swift test 484/0 (2026-12-04). Post-archive
  runner runs: 47369241585 (lint failed on the un-allowlisted breaches — the
  gate working), 47370941229 (Archive refusing the open change by design;
  build gated behind it). The green Archive+build+lint run after this archive
  is the closing evidence.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-ci-2 | tools/lint_limits.py allowlist (048f88d): local run exit 0 with five allowlisted warnings; synthetic 801-line Sources/tob/LintSyntheticBreach.swift → exit 1 (file removed after); grown-past-pin (pin lowered to 10 in a temp copy) → exit 1; shrunk-entry warning path printed the removable-entry line. Local swift test 484/0 twice (2026-12-04). Runner runs 47369241585 (lint failed on the un-allowlisted five — the gate working) and 47370941229 (Archive refusing the open change; build gated behind archive). The post-archive Archive+build+lint green run is the closing evidence. |

## Where these lessons go

- `specs/ci/context.md`
