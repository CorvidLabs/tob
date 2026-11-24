# Plan — readme-user-guide

## Approach
Rewrite README.md as a user guide (install → setup → everyday commands →
command reference → short feature sections → links). Split the moved material
into two new docs: docs/DEVELOPERS.md and docs/AGENTS.md, cross-linked from a
"Learn more" table. Command reference checked against `tob --help` output.

## Out of scope
Any source change; CHANGELOG contents; spec files.

## Steps
1. Write the three docs.
2. Verify links, no `swift run` in README, `swift build` green.
3. Approve, check, review gate, ship.

## Risks
Docs-only: a stale command example is the main risk; the reference table was
checked against the built binary's help.

## Constraints consulted
Leif's request (2026-11-24); English-only rule.
