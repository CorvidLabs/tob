---
change: quest
artifact: plan
---

# Plan

## Approach

The command code is already on this branch. This change records it, then one manager fork writes two files that share nothing: the cases file, and `docs/QUEST.md`.

## Out of scope

Starting Qwen or Flint from `tob quest loop`. Pushing. The tob6 exit-code build.

## Steps

1. Record REQ-core-18.
2. Fork. Left half: `.chough/cases/quest.cases.toml`. Right half: `docs/QUEST.md`.
3. The manager folds both inbox reports and keeps only those paths.

## Risks

A side quest could be mistaken for a command that launches a worker. The doc says it does not.

## Constraints consulted

TOB-1, TOB-2, TOB-8. Chough plan fork: one manager, two workers, no shared file.
