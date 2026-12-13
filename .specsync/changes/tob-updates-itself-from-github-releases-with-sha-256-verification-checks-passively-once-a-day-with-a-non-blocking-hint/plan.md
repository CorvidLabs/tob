---
change: tob-updates-itself-from-github-releases-with-sha-256-verification-checks-passively-once-a-day-with-a-non-blocking-hint
artifact: plan
---

# Plan

## Approach

# Plan

## Approach
Red-first: pin the self-update seam (fetch/verify/install with a fake release
server on localhost, checksum mismatch refusal, offline refusal), the daily-stamp
hint logic (stamp fresh = no network; stale = one bounded check; newer found =
hint; current/offline = silent), and the guide/onboard content pins. Then
implement Sources/TobKit/SelfUpdate.swift + the tob update command + hint wiring.

## Out of scope
Auto-update without explicit consent (the hint never self-installs); Windows;
oMLX-side anything; brew integration.

## Steps
1. chough next; read scripts/install.sh (the install logic to mirror) and the
   version-constant cases.
2. Red pins in SelfUpdateTests; implement; suite + lint; evidence rows; commit (no push).

## Risks
GitHub API rate limits (bounded, one check/day cached); install path permissions
(plain failure with the message); macOS Gatekeeper on downloaded binaries
(ad-hoc signed release asset — mirror install.sh exactly).

## Constraints consulted
TOB-19 source lines; core.version-constant cases; REQ-core-cli-update-1 draft.
