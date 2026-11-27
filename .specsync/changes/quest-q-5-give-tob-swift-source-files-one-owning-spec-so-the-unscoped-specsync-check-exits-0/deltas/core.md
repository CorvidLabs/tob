# Delta — core

Quest q-5: core spec ownership change.

## Modified

### SPEC SECTION Dependencies

- The quest store surface (`Sources/TobKit/Quest.swift`) moves out of core's owned
  files into the new `quest` module; `Sources/TobKit/PartyDps.swift` (party DPS,
  shipped in #44) joins core's owned files. Frontmatter `files:` edits applied
  directly under the fix-19 precedent (REQ-image-9).
