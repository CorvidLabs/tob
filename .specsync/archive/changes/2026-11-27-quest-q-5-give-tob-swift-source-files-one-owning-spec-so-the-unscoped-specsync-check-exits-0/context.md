---
change: quest-q-5-give-tob-swift-source-files-one-owning-spec-so-the-unscoped-specsync-check-exits-0
artifact: context
---

# Context

## What led here

Quest q-5: tob's own unscoped `specsync check` passes. The q-5 subquests q-5-1 and q-5-2
(q-5-1: single owner for `Sources/tob/Tob.swift` and `Sources/TobKit/TobKit.swift`; q-5-2:
`Sources/TobKit/Quest.swift` in a spec) and the unscoped-check verification goal q-5-3
were carried by the q-5 night plan.

The duplicate-ownership failure the subquests describe was resolved on main during release
0.3.1 prep: `specs/image/image.spec.md` gave up `Sources/tob/Tob.swift` and
`Sources/TobKit/TobKit.swift`, core kept them, and the `REQ-image-9` paragraph records the
fix-19 precedent ("file ownership and documentation are separate concerns"). Unscoped
`specsync check` therefore exited 0 on main.

Before this change, at the base revision, the unscoped `specsync check` was red on file
coverage: 18/19 files covered, the only uncovered file being `Sources/TobKit/PartyDps.swift`
(unowned); after this change the unscoped check exits 0 with 19/19 coverage.

## Decisions

1. Tob.swift — one owning spec, core-only ownership justified. No new shell module, no
   symbol split: SpecSync's ownership model is file-level, and a second claimant fails the
   check; symbol-level ownership would be a second ledger, which the fix-19 precedent rejects.
2. TobKit.swift — shared kit owned by core alone; modules consume it, and behaviour
   implemented in the kit is documented in the consuming module's requirements.
3. Quest.swift — quest module spec created at `specs/quest/quest.spec.md`; `Quest.swift`
   removed from the core spec's `files:` list (single claimant).
4. PartyDps.swift — added to the core spec's `files:` list; it was the only uncovered file
   (18/19 -> 19/19), and the `partyDps` / `renderPartyDps` aggregation lives in the kit behind
   core's `tob agent status`.

## Constraints

- Specs + policy only; no product code changes.
- Strict-mode scaffold warnings (60, all draft-scaffold) are a separate future slice and were
  left alone tonight.

## Open questions

None blocking this slice; the strict-mode companion fill is the named follow-up.

## Erratum 2026-11-27 — orchestrator (t14z)

Second-family review (r-q5b) found three Returns cells in the Public API table
wrong (date→Date?, questMarkdown→String, subquestMarkdown→String), introduced by
the fix commit 927fed3. Orchestrator corrected the three cells against
Quest.swift:176/:189/:209 in commit r-q5b-fix. The worker's original fix round
otherwise verified clean row-by-row.
