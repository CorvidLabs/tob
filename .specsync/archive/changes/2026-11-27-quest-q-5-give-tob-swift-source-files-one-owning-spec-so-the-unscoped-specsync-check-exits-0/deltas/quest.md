# Delta — quest

Quest q-5: new module spec for the quest module.

Adds `specs/quest/quest.spec.md` (module `quest`) as the owning spec for
`Sources/TobKit/Quest.swift`. The source file was previously claimed by the core module
spec; this delta gives it a module of its own and removes the duplicate claim.

## Added

### SPEC SECTION quest module

- `Sources/TobKit/Quest.swift` — quest module spec `specs/quest/quest.spec.md` covering the
  quest store surface: quests root, quest/subquest file URLs, create/read/list/handoff/loop/
  log/done/block, markdown renderers and the loop snapshot.

## Modified

- None.
