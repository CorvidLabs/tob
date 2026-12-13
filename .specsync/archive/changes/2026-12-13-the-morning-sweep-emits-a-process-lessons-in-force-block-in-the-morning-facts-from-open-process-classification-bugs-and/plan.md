---
change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
artifact: plan
---

# Plan

## Approach

# Plan

## Approach
Red-first: pin the block assembly from fixture bugs + journal posts (rule lines,
leak-refusal, absent-inputs-absent-block, lenient skip), then implement the
collector and expose it through a real entry point. (Corrected 2026-12-13 after
review B1: the collector is **not** implemented in the daemon's morning-facts
path — the daemon stays domain-free (REQ-daemon-1); the block is exposed by
`tob morning-lessons`, the surface the morning-facts seat's task calls.)

## Out of scope
Any new bug/journal authoring surface; the morning schedule itself; site's
morning-lessons rendering.

## Steps
1. chough next; read Daemon.swift's morning-facts job + the q-10 run-history pins.
2. Red pins in DaemonTests; implement; suite + lint; evidence rows; commit (no push).

## Risks
Journal front matter varies by post — lenient parsing per the pinned shape;
leak-guard must run on assembled lines.

## Constraints consulted
TOB-20 source; REQ-core-morning-lessons-1 draft; leak-guard lesson (2026-11-22).
