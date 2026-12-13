## Added

### REQUIREMENT REQ-core-morning-lessons-1

The morning sweep SHALL emit a "process lessons in force" block in the morning
facts, assembled from the repository's own records: one lesson per open
process-classification bug in `.chough/bugs/` (the bug's symptom and its expected
behavior — the detection rule, not the story) and one lesson per `learned`-kind
journal post from the trailing week in `knowledge/journal/`. Each lesson SHALL
cite its rule; lessons SHALL NOT narrate and SHALL NOT carry local paths, user
or host names. Absent inputs SHALL mean the block is absent entirely — never an
empty header. The block SHALL derive through lenient parsing of the same records
the repo already holds (bug front matter `status`/`classification`, journal front
matter `kind`/date); malformed entries are skipped, never a crash. The rest of
the morning facts and the daemon's other jobs SHALL be unchanged.

#### Acceptance Criteria

- AC1: the morning-facts output gains the "process lessons in force" block with
  one line per open process bug (symptom → expected) and one per learned post
  from the trailing week.
- AC2: each lesson cites the detection rule — no narration, no leaking paths,
  users or host names.
- AC3: absent inputs mean the block is absent entirely, never an empty header.
- AC4: lenient parsing of bug and journal front matter; malformed entries are
  skipped, never a crash.
- AC5: the rest of the morning facts and the daemon's other jobs are unchanged;
  the full test suite passes.

#### Source

Criterion TOB-20 (hi/tob.md): Leif, 2026-12-12 — asked for compounding knowledge
("do we have any mechanism to compound knowledge and learn through tob?") and
approved the morning-lessons fix with "Yes, I want you to do that" (pi chat
01a26571, ~1180-1230). Prior capture under session 2026-12-12-tob20-morning-lessons.