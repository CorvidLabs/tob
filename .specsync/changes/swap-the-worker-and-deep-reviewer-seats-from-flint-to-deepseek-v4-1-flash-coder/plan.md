---
change: swap-the-worker-and-deep-reviewer-seats-from-flint-to-deepseek-v4-1-flash-coder
artifact: plan
---

# Plan

## Approach

One mechanical swap: the seatsTemplate constants (Onboard.swift) gain a
deepseek worker seat and the Qwen4 model id; every shipped example and roster
that named flint-worker, flint-reviewer or flint-oQ4e renames to the DeepSeek
equivalents; the flint template files leave both template directories. No new
abstractions; the delta only updates REQ-core-43's roster sentence and adds
the swap's acceptance criteria.

## Out of scope

- Historical and evidence records (bakeoffs, scores, review front-matter,
  CHANGELOG) — they stay as records of what was.
- Any model download, oMLX server config or seat-runtime change.

## Steps

1. Swap seatsTemplate + the Qwen4 id in Onboard.swift.
2. Rename shipped examples: Tob.swift guide, Commands/Harness.swift help,
   TobKit.swift orchestra summary, Dashboard roster, Quest worker vocabulary.
3. Docs current-seat rows: OMLX, ORCHESTRATION, DESIGN-provider-layer, AGENTS,
   MODELS, REVIEWING, README.
4. Retire the flint templates from both template dirs; update the glm53 and
   qwen4 orchestrator templates.
5. Tests: OnboardTests roster assertions; DashboardTests model key.
6. Full suite, lint, specsync check; push; PR review.

## Risks

- A stale flint reference survives in a shipped surface — mitigated by the
  acceptance criterion and a repo-wide grep before review.
- The live onboard test drives a real seat; the rename keeps its worker name
  in step with the template.

## Constraints consulted

- TOB-5 (local-first seats; the roster stays on oMLX ids).
- The req delta rules: full SHALL text under the requirement heading, one
  Acceptance Criteria block, case-sensitive heading.
