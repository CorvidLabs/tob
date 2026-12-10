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
