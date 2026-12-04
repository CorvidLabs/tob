---
change: size-and-complexity-lint-gate-fail-ci-on-file-ceilings-past-800-lines-or-cyclomatic-complexity-past-15-with-the-five
artifact: context
---

# Context

PR #75 lands the lint gate from the size-complexity-limits branch; its first CI
run failed on the five pre-existing breaches (Tob.swift 3674, ComfyUI 2113,
Character 1331, RuneParsers 1178, RuneSession 868). The ceiling must hold for
new code without blocking the repo on the split batch that has not run yet, so
the gate gets an explicit, count-pinned allowlist that dies entry-by-entry as
files are split.
