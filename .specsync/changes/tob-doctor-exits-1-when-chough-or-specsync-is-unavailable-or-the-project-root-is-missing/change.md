---
id: tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing
state: verifying
type: feature
base_commit: a0124161d4f81c5df42feb75492947f152b468e6
---

# Tob doctor exits 1 when chough or specsync is unavailable or the project root is missing

## Intent

tob doctor exits 1 when chough or specsync is unavailable or the project root is missing

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- a) Doctor with a missing root ('-r <no-such-dir>') exits 1 with a plain 'no such project root' line BEFORE any child is launched. b) Doctor with a non-launchable chough or specsync executable (injected clients pointing at missing paths, real command handler) completes the report but exits 1, keeping the existing '(chough unavailable: …)'/'(specsync unavailable: …)' annotations and adding a '✗' failure line per missing binary. c) Old input still passes: with both children succeeding the command still exits 0 and prints '═══ doctor complete ═══' (pinned with fake zero-exit children); a child that reports failure still exits 1 as today. Satisfies TOB-6.

## No-spec Rationale

Not applicable
