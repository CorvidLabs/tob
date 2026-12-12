# Lesson bundle: party-tok-s-per-terminal-not-a-borrowed-newest-file-rate

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Party-tok-s-per-terminal-not-a-borrowed-newest-file-rate
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/PartyDps.swift, Sources/TobKit/PiSessionUsage.swift, Tests/TobKitTests/PartyDpsTests.swift
- **Acceptance**: Two terminals sharing one cwd each render their own session's rate; a non-pi terminal (zsh, grok) renders the missing marker, never a borrowed rate; all other REQ-core-54 criteria unchanged

## Evidence

- Verification commit: `bf40e0cec50ed0aae30d0533b14dd84d6ae7f6fe`
- Base commit: `0b8625081b74be8ffd5e1c60ff515df197057b0e`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Live finding from q-3's party investigation (finding 3, quest q-7): the party
table rendered one borrowed rate for every terminal rooted at the same cwd —
`partySeats` selected the slug directory's newest session file per cwd, and
six live rows all showed 44.35 tok/s. Terminals that run no pi process (zsh,
grok) borrowed a pi session's rate too. Grok round 5 flagged the shared-rate
render as a real finding; Leif prioritized the fix after q-5.

Root causes (file:line on main at 0b862508):
1. `partySeats` → `sessionTps(cwd:startedAt:env:)` picks
   `PiSessionUsageSampler.newestSessionFile` per cwd — shared cwd, shared
   "newest", borrowed rate.
2. No agent-kind check: a zsh or grok terminal enters the same sampling path.

## From the change's testing.md

# Testing

- Full suite: 662 tests, 1 skipped, 0 failures (branch q7-party-tps).
- New pins:
  - `testPartySeatsSharedCwdTerminalsGetTheirOwnSessionRates` — fails
    without the anchor selector (both rows borrowed the newest writer).
  - `testPartySeatsNonPiTerminalShowsTheMissingMarkerNotABorrowedRate` —
    fails without the agent-kind skip.
- Live verification on this Mac: 14 herdr rows; zsh/grok rows render the
  marker; the pi terminal with a live session renders its own rate.

## Where these lessons go

- `specs/core/context.md`
