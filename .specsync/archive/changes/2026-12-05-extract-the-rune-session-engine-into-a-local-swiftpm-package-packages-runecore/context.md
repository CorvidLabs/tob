---
change: extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore
artifact: context
---

# Context

Leif, 2026-12-05: "could we make all of the internal rune stuff in Tob into
like its own separate package? I'd love to separate out into reusable packages
internally ... not just have a ton of files in one module." The rune session
engine (PTY runner, session + pending turns, parsers, screen, tables, result)
is 2,867 lines across eight files in Sources/TobKit with ZERO TobKit
dependencies (Foundation/Darwin only) — a clean package seam. RuneHarness
(456 lines) implements tob's Harness protocol and reads seats/templates
config, so it stays with the other backend glue. He chose the in-repo local
package shape (Packages/RuneCore, .package(path:)) over a separate repo.
