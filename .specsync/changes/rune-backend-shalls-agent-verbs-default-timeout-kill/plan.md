---
change: rune-backend-shalls-agent-verbs-default-timeout-kill
---
# Plan

## Approach
Wire the six SHALLs in order: verb resolution (Tob.swift call sites through
makeRuneHarness), Herdr-absent default, --timeout threading, idempotent kill,
live-suite rune leg, README. Tests for each behavior.

## Out of scope
The port itself (merged in #74's commits); requirement text.

## Steps
1. Verb wiring + default fallback (Tob.swift:2421/:2491/:2541,
   AgentCommandHarness).
2. Timeout + idempotent kill (RuneSession/RuneHarness).
3. Live-suite rune leg (herdr-templates/tob-live-smoke.md).
4. README + full suite.

## Risks
Default-backend behavior change: seats that previously hard-failed now run
rune — acceptable, that is the SHALL.

## Constraints consulted
corvid-agent's #74 review; Leif's 'Implement fully'; the archived rune
design docs.
