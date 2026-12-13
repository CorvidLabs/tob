---
id: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
state: verifying
type: feature
base_commit: a74ca448fdf7f93ad04d7a53fe759140ec347ffb
---

# The morning sweep emits a 'process lessons in force' block in the morning facts from open process-classification bugs and the week's learned journal posts; each lesson cites its detection rule (symptom and expected), absent inputs mean an absent block

## Intent

The morning sweep emits a 'process lessons in force' block in the morning facts from open process-classification bugs and the week's learned journal posts; each lesson cites its detection rule (symptom and expected), absent inputs mean an absent block

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- AC1: the morning-facts job's output gains a 'process lessons in force' block listing one line per open process-classification bug (symptom -> expected detection rule) and one line per learned-kind journal post from the trailing week. AC2: each lesson cites the rule (symptom and expected), not the story — no narration, no file paths with user or host names. AC3: absent inputs (no open process bugs, no learned posts this week) mean the block is absent entirely, never an empty header. AC4: the block derives from the same records the repo already holds (.chough/bugs/ front matter classification + knowledge/journal front matter kind/date) read through lenient parsing; malformed entries are skipped, never a crash. AC5: the rest of the morning facts and the daemon's other jobs are unchanged; the full suite passes.

## No-spec Rationale

Not applicable
