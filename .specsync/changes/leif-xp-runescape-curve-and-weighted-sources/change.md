---
id: leif-xp-runescape-curve-and-weighted-sources
state: verifying
type: feature
base_commit: 033b6416bbe9788a8aa9e26746ae090d6a5e572e
---

# Leif-xp-runescape-curve-and-weighted-sources

## Intent

leif-xp-runescape-curve-and-weighted-sources

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- REQ-core-26 accepts curve sqrt and classic (classic is the default); the classic-curve thresholds are pinned (L1=0, L2=83, L3=174, L10=1154, L50=101333, L92=6517253, L99=13034431, cap 99); four weighted sources from ~/.config/tob/xp.toml with shipped defaults (requests, tokens_per_second, confidence, tob_use) plus a name map; a shared model total pays no seat; a borrowed tok/s pays nothing; confidence 0 pays 0 and confidence at full_at pays the full award; the panel shows level, XP into the next threshold and four source bars, still naming each number's source; XP display-only; the flint extract still computes level 0 and 85 XP at curve sqrt

## No-spec Rationale

Not applicable
