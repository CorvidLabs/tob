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
