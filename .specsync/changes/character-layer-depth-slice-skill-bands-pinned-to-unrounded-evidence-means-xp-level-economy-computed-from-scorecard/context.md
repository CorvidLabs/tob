---
change: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
artifact: context
---

# Context

Quest q-10 (tob 1.0 character layer, tob issue 33): agents as characters with
evidence-fed stats. The design at `docs/DESIGN-character-layer.md` was
human-approved (Leif, pi chat, 2026-11-24, "I approve"). This change is the
depth slice over the evidence pipeline: skill bands pinned to unrounded
evidence means, the XP/level economy computed from scorecard rows (level
curve as config in the profile schema, level and xp-to-next), and per-stat
provenance in the extended profile front-matter schema — plus the tests
(level-curve boundaries, provenance round-trip, golden panel output).

Two things a session picking this up mid-flight must know:

- The dispatch's premise was that the character panel v0 had already shipped
  (`Sources/TobKit/Character.swift`, the `agent status` command with
  `--panel`/`--ascii`). This checkout (branch char-depth, base 8df3e20)
  contains neither: no `Character.swift`, no `agent` subcommand, no
  `agent status` anywhere in `Sources/` or `Tests/`. The sibling session
  story (2026-11-25-q-4-1) confirms the panel was tracked as a separate
  workstream ("when the character panel lands REQ-core-26/27"). This change
  therefore implements the claimed v0 surface together with the depth
  slice, against spec `core` (REQ-core-29/30, REQ-core-1 modified). If the
  separate v0 workstream turns out to exist elsewhere, the pure-compute
  module here is the merge point.
- The leak-guard host-name collision (open chough bug
  `2026-11-22-leak-guard-flags-the-repo-s-own-directory-name-in-declared`):
  this Mac's host name collides with the CLI's source directory, so the
  command entry file path is stored redacted in the native records —
  `Sources/<redacted:host-name>/<redacted:host-name>.swift`. The real
  path — the CLI's main executable source, the package's `@main` entry
  file under `Sources/` (`rg -l '@main' Sources` finds it) — is not
  spelled out in the live workspace because the guard reads it as a
  host-name leak; per Leif's option-1 ruling (pi chat t14z, 2026-11-25)
  and the seats-harness precedent the collision is handled in the change
  records, not in chough.

Rules that bind the build:

- Never hand-edit `specs/core/requirements.md`; the delta at
  `deltas/core.md` is applied by SpecSync at `change check`.
- The level curve formula is the approved §4 formula; the slice adds the
  config knobs (`curve`, `base`) and the documented scorecard adapter
  contract, both now in `docs/DESIGN-character-layer.md` §11 (written
  design-first, before any code).
- The completion threshold (`completion_min_chough`, default 50) is the
  v0 adapter's deterministic read of the ledger rule for "rows tied to a
  chough session that reached done"; it is a documented judgment call
  (see §11.3) and was flagged in the scope report.
