---
id: character-layer-depth-slice-skill-bands-pinned-to-unrounded-evidence-means-xp-level-economy-computed-from-scorecard
state: verifying
type: feature
base_commit: 8df3e203d9c509a7e2354a6df0461ce0701816d5
---

# Character layer depth slice: skill bands pinned to unrounded evidence means, XP/level economy computed from scorecard rows (configurable level curve, level, xp-to-next), per-stat provenance in the profile front-matter schema, with level-curve boundary, provenance round-trip and golden panel tests

## Intent

Character layer depth slice: skill bands pinned to unrounded evidence means, XP/level economy computed from scorecard rows (configurable level curve, level, xp-to-next), per-stat provenance in the profile front-matter schema, with level-curve boundary, provenance round-trip and golden panel tests

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Depth slice on the merged character-panel v0 (q-18), building on Sources/TobKit/Character.swift. Unrounded bands pinned: band(forMean:) returns 1/2/3/4/5 at 49.9/50.0/65.0/75.0/90.0 and 2/3/4 at 64.9/74.9/89.9 (a mean of exactly 65, 75, 90 belongs to bands 3, 4, 5); a row set whose unrounded code mean is 74.9 computes skill level 3 even though its 1-decimal display rounds to 75.0, and mean 64.5 computes 2 (a rounded 65 would be 3); the flint extract's pooled process mean (76.4 over 14 values) computes 4; the cap applies to every skill with fewer than 3 scored rows (v0 code deviates for process/testing; align and test). Level-curve config: character_config level_curve {curve, base} and xp_awards {completion, review_verdict, completion_min_chough} in the profile front matter (design 11.1/11.2) parse and validate (curve sqrt only, base positive integer, plain errors naming the bad value), and drive level and xp-to-next; default sqrt/100 reproduces v0 exactly on the committed extract (xp 85, level 0, xp_next 100); boundaries xp 0/99/100/399/400/899/900/10000 -> 0/0/1/1/2/2/3/10 with next 100/100/400/400/900/900/1600/12100; base 25 gives xp 25 -> level 1 next 100; negative xp clamps. Award config drives the economy: flint rows with review_verdict 30 compute xp 130; completion_min_chough 10 makes the chough-10 row complete and xp 125. Provenance: review_accuracy cites exactly the three reviewer rows as scorecard:<file>:1:2026-11-20 20:30, :2:2026-11-20 21:10, :7:2026-11-21 01:25; tasks_completed cites exactly scorecard:<file>:8:2026-11-21 10:05; synthetic rows carrying test_pass_rate compute the 0-1 mean (two decimals) with row citations; the committed extract still computes test_pass_rate null with an empty list; every null stat carries an empty list. Front-matter round-trip: a profile front matter with hand-written keys plus full character: (design 3 shape) and character_config: blocks parses and re-emits byte-stable idempotent (canonical text re-emits byte-identical; a malformed block is a plain error; stored v0 JSON decodes leniently). Golden panel: --panel flint on the committed extract renders exactly the design 11.5 sheet (roster FLINT Lv 0 · 85/100 xp; skills in fixed order incl. testing 0; stats review-accuracy 60% · tests n/a · gate-discipline n/a · throughput n/a; per-stat provenance lines; party: none; log line from the newest row), default glyphs and strict --ascii (no byte >= 0x80). --profile: a temp profile with review_verdict 30 renders 130/400 xp; missing file and invalid config are plain errors. --json gains tasksCompleted and tasksCompletedProvenance. v0 behavior on old inputs is otherwise unchanged (roster, party, log, stale marker, read-only, unknown panel).

## No-spec Rationale

Not applicable
