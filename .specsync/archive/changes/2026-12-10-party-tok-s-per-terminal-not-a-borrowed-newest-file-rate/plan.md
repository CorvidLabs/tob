# Plan

## Summary

Make the party table honest per terminal: only pi terminals sample sessions,
sharing-cwd pi terminals select their own session by created_ms anchor.

## Approach

Fix inside the existing sampling path: carry two facts per herdr sample
(agent kind, created_ms anchor) and let the party table decide with them.
No new module, no public API change.

## Out of scope

- The oMLX machine-wide tok/s counters stay untouched.
- The rune path's session selection is unchanged (anchors unknown there).

## Steps

1. `AgentSample` gains `createdMs` (from `hc get` per pi terminal) and
   `agentKind` (from `hc ls` `agent`).
2. `partySeats(herdr:rune:env:)` skips sampling for agent kinds other than
   `pi` — their tok/s is nil.
3. `PiSessionUsageSampler.sessionStartingClosestAfter(cwd:anchor:)` selects
   the session whose header timestamp is the smallest at/after the anchor.
4. `sessionTps` prefers the anchor-selected session, falls back to
   newest-writer.

## Files

- Sources/TobKit/PartyDps.swift
- Sources/TobKit/PiSessionUsage.swift
- Tests/TobKitTests/PartyDpsTests.swift
- specs/core/requirements.md (via the approved delta)

## Risks

- `hc get` per pi terminal adds one subprocess per row; bounded by live
  terminal count, read-only.

## Constraints Consulted

- REQ-core-54: each row's tok/s comes from the session itself, never a guess.
- TOB-9: tests prove real behavior (the shared-cwd pin fails without the
  selector; the non-pi pin fails without the skip).
- Lint limits: every file under 800 lines, complexity ≤ 15.

## Verification

- Full `swift test` green with the two new pins.
- Live: `tob agent status` renders per-terminal rates (verified on this Mac:
  zsh/grok rows show the marker, tob-bonsai shows its own session's rate).

## Artifacts

- plan.md, tasks.md, testing.md, docs.md, deltas/core.md
