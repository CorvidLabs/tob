# Delta — core

Quest q-5: core spec ownership change.

The frontmatter `files:` edit may stay direct at definition time per the fix-19 precedent,
but this delta names the core-side change: the quest module now owns `Sources/TobKit/Quest.swift`,
and `Sources/TobKit/PartyDps.swift` joins the core module files (the only uncovered file;
coverage 18/19 -> 19/19).

## Modified

### Files

- Remove `Sources/TobKit/Quest.swift` from the core module files (now owned by `quest`).
- Add `Sources/TobKit/PartyDps.swift` to the core module files.

## Added

- None.
