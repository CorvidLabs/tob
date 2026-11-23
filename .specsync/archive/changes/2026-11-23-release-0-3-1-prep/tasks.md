---
change: release-0-3-1-prep
artifact: tasks
---

# Tasks

## Steps

1. Orchestrator: dedupe `specs/image/image.spec.md` `files:` frontmatter (done at
   definition time); write core/package/image deltas; create the changelog fragment.
2. Worker (Flint): in `Sources/tob/Tob.swift` remove `defaultSubcommand:
   GenerateImage.self` from the image command configuration and bump the CLI version
   literal to `0.3.1`; in `Sources/TobKit/TobKit.swift` bump the TobKit version literal
   to `0.3.1`; update tests that pin the default subcommand or the old versions; add a
   regression test that `tob image` with an unknown word exits with a usage error
   without queueing anything.
3. Orchestrator: `CHANGELOG.md` 0.3.1 section and `README.md` version line.
4. Orchestrator: `swift test`, unscoped `specsync check`, `chough cases run` for the
   affected cases, `chough change ready`, checker, then the review gate.

## Done when

Unscoped `specsync check` exits 0, the regression test pins the hardening, versions are
consistent everywhere (grep-verified), and the change passes its review gate.