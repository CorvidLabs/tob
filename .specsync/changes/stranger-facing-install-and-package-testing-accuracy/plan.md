# Plan

## Approach

Leif's ruling A: amend REQ-package-3 (renamed from REQ-pkg-3) through this
change's delta — the SHALL covers external dependencies; the in-repo path
package `Packages/RuneCore` is part of tob's own source. Then align
testing.md's manual QA and the README install section. Worker seat does the
README + testing.md edits; qwen38-reviewer reviews.

## Out of scope

- Visibility flip, history rewrite, new public repo, runners, GitHub settings,
  vulnerability reporting, PR #99, approvals.json.

## Steps

1. Delta amendment (this change).
2. Worker edits README + testing.md.
3. Verify: rg checks, swift test, specsync check.
4. Review, ship, PR.

## Risks

- The manifest/resolved pin check may show drift beyond RuneCore — report, do
  not fix in this slice.

## Constraints consulted

- Leif's ruling A (2026-12-06); Grok's recheck findings; TOB-1 (readable at a
  glance), TOB-2 (stable non-interactive output).
