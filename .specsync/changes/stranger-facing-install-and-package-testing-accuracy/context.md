# Context

Grok's 2026-12-06 recheck of the private repo (relayed by Leif's dispatch): the
README claims "The repo is public" above a curl install line that works for
nobody else while the repo is private, and specs/package/testing.md's manual QA
expects six git@ SSH URLs and "no HTTPS endpoint hit", while Package.swift uses
HTTPS exact pins plus the in-repo RuneCore path package (added in #87,
cd3a455a). Leif ruled (2026-12-06, option A): amend REQ-pkg-3 through this
change — the in-repo path package is tob's own source, not an external
dependency — then align testing.md and the README install section.

Slice boundaries: no visibility flip, no history rewrite, no PR #99 touch, no
hand edits to requirements.md (the amendment goes through this change's delta).

## Ruling on the Constraints prose (2026-12-06)

qwen38-reviewer's ship review blocked on the module Constraints section
(specs/package/requirements.md:75-84): it still said "No local-path
dependencies, ever" and cited REQ-pkg-3, contradicting the amended
REQ-package-3. The delta grammar cannot reach Constraints prose in
requirements.md (SPEC SECTION targets the module .spec.md file; verified
against spec-sync's source and by experiment). Leif ruled option A: a one-time
hand edit of the Constraints prose as part of this change, recorded here. The
edit renames the REQ citations and scopes the no-local-path rule to external
dependencies, matching the amended requirement.
