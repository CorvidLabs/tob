---
id: runner-policy-guard-parses-workflow-yaml-the-substring-grep-bypasses-are-real-grok-round-3-major-1
state: verifying
type: bug_fix
base_commit: eb8184f46cf1ba72b82754cec412637237d29544
---

# Runner-policy-guard-parses-workflow-yaml-the-substring-grep-bypasses-are-real-grok-round-3-major-1

## Intent

runner-policy-guard-parses-workflow-yaml-the-substring-grep-bypasses-are-real-grok-round-3-major-1

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- All round-3 bypass shapes (quoted block list, folded scalar, matrix flow, .yaml, hosted job while private) fail the guard; current tree passes private / fails public with jobs named; unresolvable runs-on and missing parser fail closed

## No-spec Rationale

Grok round-3 MAJOR 1: the guard's substring greps pass trees that violate both phases (quoted block lists, labels strings, folded scalars, matrix flows, .yaml glob, if:false decoys, comments); replace with a real YAML parse of jobs.*.runs-on that fails closed
