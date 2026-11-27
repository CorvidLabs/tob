---
id: quest-q-5-give-tob-swift-source-files-one-owning-spec-so-the-unscoped-specsync-check-exits-0
state: verifying
type: documentation
base_commit: 158ddc76ceb211b0123e9d78d5cb51b8a3f9e520
---

# Quest q-5: give Tob Swift source files one owning spec so the unscoped specsync check exits 0

## Intent

quest q-5: give Tob Swift source files one owning spec so the unscoped specsync check exits 0

## Affected Canonical Specs

- `core`
- `quest`

## Acceptance Criteria

- unscoped `specsync check` exits 0 from the repo root with no duplicate ownership and 100% file coverage, `swift test` is green, and no product code changed

## No-spec Rationale

Not applicable

## 2026-11-27 orchestrator note (t14z)

Delta heading-format fixes during ship prep: chough's delta check requires
`### REQUIREMENT <id>` or `### SPEC SECTION <name>` items (three mechanical
rewrites; substance unchanged). Core's delta now targets the Dependencies section
to record the ownership move; `deltas/core.md` went through three format attempts
before this one (logged in context.md erratum).
