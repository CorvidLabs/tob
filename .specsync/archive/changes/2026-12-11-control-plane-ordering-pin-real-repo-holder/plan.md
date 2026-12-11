# Plan

## Approach

git init the probe checkout, seed `.git/tob-writers/<self-pid>.json` with this
test process's pid (bootID omitted on purpose so liveHolders treats it as
live), assert the cap wording wins and the holder list is untouched.

## Out of scope

- Any production behavior change.

## Steps

1. Harden the pin; 2. red-check by moving the cap block (done, recorded);
3. reason fallback; 4. suite + lint.

## Risks

- The seeded record must survive `liveHolders`' freshness window — the
  recordedAt is now, the pid is the live test process.

## Constraints Consulted

- TOB-9: a pin that cannot fail is not a pin (the #119 lesson, sharpened by
  corvid-agent round 2).

## Verification

- Red-check recorded (guard-first order → "held by another live agent"
  refusal, pin fails); green at the correct order; full suite + lint.
