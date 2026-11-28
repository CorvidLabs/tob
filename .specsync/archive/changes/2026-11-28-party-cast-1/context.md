# Context — party-cast-1

## Why

Leif's work plan Tracks B+C, with four interview decisions (pi chat t14z,
2026-11-27): characters come from user config ONLY
(`~/.config/tob/seats.toml`, `TOB_SEATS` override; README documents the
format; nothing machine-specific ships); XP feeds first from scorecards +
merged-PR records; the party council fans out to advisor seats in turn and
collects verdict files; the advisor review round covers all tracks so far.

## Design anchors

- docs/DESIGN-party-layer.md: roles, party file, cast, section 9.2 commands,
  section 9.3 council.
- docs/DESIGN-character-layer.md: evidence sheets, honest empty state.
- The harness design lists cross-process outcome persistence as deferred —
  section 9.2's commands need it, so it is built FIRST here (the work plan
  says: build what a chosen feature needs; this is that dependency).
- XP stays display-only: it never influences dispatch, prompts or ranking.

## Out of scope (Leif's deferred list — do NOT build)

Review-independence enforcement (party-layer §7), the quest board/claiming
(§5.3, 5.4, 5.7), guild and project override layers (§3, 4). If a chosen
feature cannot work without one of these: stop at that point, say which
dependency was hit, offer the smallest stand-in. Rewards are specified next
to the board and casting next to the independence levels — the two expected
collisions.

## Dead ends

(none yet)
