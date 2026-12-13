# Changelog — morning lessons: the "process lessons in force" block for the morning facts (q-20, TOB-20)

- **Added**: `Sources/TobKit/MorningLessons.swift`, the morning sweep's lessons
  collector (REQ-core-morning-lessons-1, TOB-20, Leif 2026-12-12: compounding
  knowledge). It assembles the "process lessons in force" block from the
  repository's own records, through lenient parsing: one rule line per open
  process-classification bug in `.chough/bugs/` — the bug's symptom and its
  expected behavior, the detection rule, not the story — and one line per
  `learned`-kind journal post from the trailing week in `knowledge/journal/`
  (title and date). Malformed front matter and malformed bodies are skipped,
  never a crash.
- **Added**: the public `MorningLessons.block(repoRoot:now:calendar:)` seam and
  the `tob morning-lessons` command that prints it — the surface the
  morning-facts seat's task calls. The block is data for the morning facts;
  the daemon's recorded output (state file, log line, status table) never
  carries a lesson line, pinned by driving the real runner with the stub
  harness over a repo whose records do yield lessons. The daemon itself is
  unchanged (REQ-daemon-1: jobs are config, the daemon knows no domain), so
  the seam lives beside the collector and the command exposes it; absent or
  empty inputs make the command print nothing and exit 0.
- **Kept**: absent inputs mean the block is absent entirely — no empty header.
  No open process bug and no learned post in the trailing week returns nil, and
  the rest of the morning facts is byte-unchanged: the status table, the state
  file and the log keep their exact shape.
- **Hardened**: a leak guard runs on every assembled line — a tilde path
  (`~/…` or `~username/…`), a percent-encoded local path, a user or
  temp-directory absolute path, an mDNS `.local` name, or the machine's host
  name as a whole word (a trailing dot does not mask it) omits that lesson,
  never the block (the 2026-11-22 leak-guard lesson). Repo-relative
  references stay: they are the rule's own vocabulary.
