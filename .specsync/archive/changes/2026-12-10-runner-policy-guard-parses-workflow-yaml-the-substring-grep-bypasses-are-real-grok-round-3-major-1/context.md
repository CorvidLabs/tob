---
change: runner-policy-guard-parses-workflow-yaml-the-substring-grep-bypasses-are-real-grok-round-3-major-1
artifact: context
---

# Context

Grok dogfood round 3 (v0.6.0 report, MAJOR 1): the runner-policy guard's
substring greps pass workflow trees that violate both phases of the REQ-ci-1
two-phase policy — quoted block lists, labels strings, folded scalars, matrix
expressions, .yaml extensions, if:false decoy jobs, same-line comments, and
hosted jobs in ci.yml while private (the private step only ever looked at
release.yml). Leif directed the fix ("why would we wanna pause??", pi chat
2026-12-10). The guard is now a YAML-real parser (scripts/runner-policy.py,
PyYAML on the runner, fail-closed on anything unresolvable).
