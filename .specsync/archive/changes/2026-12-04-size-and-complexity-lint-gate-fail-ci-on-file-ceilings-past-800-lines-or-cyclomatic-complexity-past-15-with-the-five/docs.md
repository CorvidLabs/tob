---
change: size-and-complexity-lint-gate-fail-ci-on-file-ceilings-past-800-lines-or-cyclomatic-complexity-past-15-with-the-five
artifact: docs
---

# Docs

- docs/DEVELOPERS.md already documents both ceilings and names the five
  breaches; add one sentence: the allowlist in tools/lint_limits.py pins their
  line counts and its entries are removed as the split batch lands.
