---
change: release-0-4-0-prep-version-bump-to-0-4-0-with-spec-readme-and-changelog-agreement
artifact: design
---

# Design

No design change: the version stays in the single shared constant
(`TobKit.version`, REQ-core-1's rule). The only structural choice is renaming
the pinning test to a version-free name so future bumps cannot leave a stale
name behind.
