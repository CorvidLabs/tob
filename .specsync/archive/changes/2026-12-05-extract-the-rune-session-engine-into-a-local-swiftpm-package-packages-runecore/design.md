---
change: extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore
artifact: design
---

# Design

- Packages/RuneCore: own Package.swift (swift-tools 6.0, one library target
  "RuneCore"), holding the eight moved files byte-identical.
- TobKit gains .package(path: "Packages/RuneCore") + the RuneCore product;
  its rune session files are deleted. RuneHarness stays and imports RuneCore.
- Lint ceilings: the moved files keep their sizes; lint stays clean.
