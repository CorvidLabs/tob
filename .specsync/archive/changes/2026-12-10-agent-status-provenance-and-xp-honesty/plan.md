---
change: agent-status-provenance-and-xp-honesty
artifact: plan
---

# Plan

## Approach

Build the provenance line in one pure function, `AgentStatus.provenanceLine`,
that takes the scorecards that were really read, the ledger's path/count/verify
state, the ledger events and the roster ids, and returns the joined clauses. The
roster branch of `render` collects every roster character whose
`sources.scorecardPath` is non-empty and hands that list to the function; the
first one is named, and the rest are counted. Replace the single default scorecard
constant with `defaultScorecardDirectoryRelativePath` plus
`defaultScorecardRelativePaths(seatIds:)`, and build the default paths after the
roster loads so one path per seat exists. Track which paths came from the default
in a set, so the "skip a missing default" rule keeps working for all of them while
an explicit `--scorecard` still fails when unreadable.

## Out of scope

- Changing `CharacterSource`, its Codable shape, or the stored character blocks.
- Changing the `--json` payload.
- Changing how XP is awarded, or retiring/aliasing the off-roster actors
  (`none`, `flint`, `qwen38`): this change only counts and names them.
- The other three q-3 findings (daemon catch-up timestamps, the launchd
  keepalive, the shared tok/s rate).

## Steps

1. Clone tob main to `/tmp/q5-clone`, branch `finding4-provenance`.
2. Replace the hard-coded default scorecard constant with the directory plus a
   per-seat path helper; update the `--scorecard` help text.
3. Build the default paths from the roster after it loads; keep the skip-missing
   and fail-on-explicit rules.
4. Extract `provenanceLine` and call it from the roster branch; name a
   source-having character or say `scorecard: none`; split the clauses; count
   off-roster ledger rows.
5. Rewrite `Tests/TobKitTests/AgentDefaultScorecardTests.swift` for the new
   contract and pin the line's shape, including the old defect.
6. Run the real command, not only the helpers (TOB-9).
7. Update `docs/DESIGN-character-layer.md` §11.5 and add a `changelog.d` entry.
8. Full suite, lint, records, commit (no push).

## Risks

- The line's wording is user-visible; anything that greps for `computed from`
  breaks. Nothing in the repository does (the design doc did, and it is updated
  here); external consumers are not checked.
- Per-seat defaults read more files than before, so a malformed sibling scorecard
  that was never read could now fail the command. Mitigated: a *missing* default
  is skipped, and an unreadable one is reported with its path — the same rule an
  explicit `--scorecard` already follows.
- The off-roster clause grows with the number of distinct unknown actors; the
  ledger is small and the clause is one line.

## Constraints consulted

- TOB-1 (readable output at a glance), TOB-6 (nothing fails silently), TOB-9
  (tests exercise the real command), TOB-10 (XP honesty).
- design §1 "every stat is computed from evidence, nothing is hand-set" and §11.5
  (the panel render this change re-pins).
- REQ-core-38 (the ledger is an award source and the panel verifies it the same
  way `tob ledger verify` does) — the verify wording is kept verbatim.
