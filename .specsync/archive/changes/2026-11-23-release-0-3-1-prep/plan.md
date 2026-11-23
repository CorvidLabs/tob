---
change: release-0-3-1-prep
artifact: plan
---

# Plan

## Approach

One change, three approved decisions. The orchestrator edits the image spec frontmatter
(direct edit at definition time, per the fix-19 precedent) and writes the deltas;
the Flint worker removes `defaultSubcommand` from the image command, bumps the two
version literals, updates any tests that pin the removed default or old versions, and
adds a regression test that `tob image <unknown>` never starts a generation. The
orchestrator writes the changelog/README updates, runs the checks, and gates for review.

## Out of scope

- The rest of side quests q-2…q-6 (quest write locking, SIGTERM forwarding, vault read
  escapes, `image 3d` path resolution, doctor exit codes).
- Tagging or releasing binaries; installing over `~/.local/bin/tob`.
- Any change to vault tooling beyond the already-executed retirement of
  `~/.local/bin/vault` (moved to `vault.retired` at Leif's instruction).

## Steps

1. Dedupe: remove `Sources/TobKit/TobKit.swift` and `Sources/tob/Tob.swift` from
   `specs/image/image.spec.md` `files:` (core keeps them).
2. Deltas: core REQ-core-1 and package REQ-pkg-5 version text to 0.3.1; image delta
   records the frontmatter dedupe and the default-subcommand removal.
3. Worker (Flint): remove `defaultSubcommand: GenerateImage.self` (Sources/tob/Tob.swift:929),
   bump `Tob.swift:17` and `TobKit.swift:13` to `0.3.1`, update tests pinning the default
   subcommand or old versions, add a regression test that an unknown `tob image <word>`
   fails as a usage error.
4. Orchestrator: CHANGELOG.md 0.3.1 section, README.md version line, changelog fragment.
5. Verify: `swift test`, unscoped `specsync check` (must now exit 0), `chough cases run`.

## Risks

- Removing the default subcommand changes behavior scripts might rely on; Leif decided
  it, and Pi always passes `generate` explicitly.
- The version strings appear in specs and docs in several places; a missed one shows up
  as a stale `0.3.0` — grep-verified before the review gate.
- Unscoped `specsync check` may surface new warnings once the duplicate ownership is
  gone (image coverage may drop); warnings are non-fatal, failures are not expected.

## Constraints consulted

- Leif's decisions of 2026-11-23 ("yes all yes") covering exactly these three items.
- The 0.3.0 release commit (bd5f748) as the pattern for which files carry version text.
- TOB-2 (stable JSON), TOB-6 (loud failures), TOB-9 (real-path tests).