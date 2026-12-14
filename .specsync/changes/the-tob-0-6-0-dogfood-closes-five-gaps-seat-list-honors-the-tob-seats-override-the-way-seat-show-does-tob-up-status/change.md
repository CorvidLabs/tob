---
id: the-tob-0-6-0-dogfood-closes-five-gaps-seat-list-honors-the-tob-seats-override-the-way-seat-show-does-tob-up-status
state: verifying
type: bug_fix
base_commit: 8eaa872ca9a2916df48f104c575f1f840449b21d
---

# The tob 0.6.0 dogfood closes five gaps: seat list honors the TOB_SEATS override the way seat show does, tob up status prints DaemonError's plain description instead of error 0, tob vault init makes agents/ a git repo so a fresh vault can tob vault sync, tob daemon status keeps JOB SEAT and state in separate columns on long job names, and the README names tob up, tob update and tob morning-lessons in the binary's own words

## Intent

The tob 0.6.0 dogfood closes five gaps: seat list honors the TOB_SEATS override the way seat show does, tob up status prints DaemonError's plain description instead of error 0, tob vault init makes agents/ a git repo so a fresh vault can tob vault sync, tob daemon status keeps JOB SEAT and state in separate columns on long job names, and the README names tob up, tob update and tob morning-lessons in the binary's own words

## Affected Canonical Specs

- `vault`
- `core`
- `daemon`

## Acceptance Criteria

- AC1: with TOB_SEATS pinned to a roster outside the config home, tob seat list prints that roster's seats (the same seats tob seat show resolves) instead of the default home's empty state; with no override it still prints the default-home empty-state line. AC2: tob up status with no daemon config prints 'scheduled jobs: none readable — daemon config not found: <path> (…)' — DaemonError's plain description — and never 'The operation could not be completed. (TobKit.DaemonError error 0.)'. AC3: after tob vault init on a fresh root, agents/ is a git repository and tob vault sync commits inside it (no 'fatal: not a git repository'); a second init neither re-inits nor overwrites. AC4: tob daemon status with a job name longer than its column keeps JOB, SEAT, SCHEDULE, LAST RUN and OUTCOME separated — no value glued to the next column, and a 'running since …' cell keeps its 'running' outcome separate. AC5: the README rows for tob up, tob update and tob morning-lessons match those commands' --help abstracts and usage. AC6: each fix ships a test that fails before the fix and passes after; the full suite and lint pass.

## No-spec Rationale

Not applicable
