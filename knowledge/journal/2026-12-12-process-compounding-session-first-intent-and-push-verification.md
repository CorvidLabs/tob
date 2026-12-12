---
id: 2026-12-12-process-compounding-session-first-intent-and-push-verification
title: "Process compounding: session-first intent and push verification become house rules"
type: journal
tags: [chough/journal, chough/learned]
date: 2026-12-12
time: 2026-12-12T00:57:24Z
kind: learned
links: [.chough/bugs/]
actor:
  - terminal: t1t7
---
# Process compounding: session-first intent and push verification become house rules

Two process bugs bit today and are now rules, not memories. (1) Bare hi captures stranded TOB-16/17 on a diverged branch — house rule 5: intent capture is inside the session, never bare (chough session new --objective first, then hi, then checkpoint --criterion). (2) A silent push failure made PR #131 an empty merge — verify every push with git ls-remote and every PR's file count before merging. Both bugs live in .chough/bugs/; both vault notes filed. Compounding = rules in files agents read at session start, not stories in chat.

Read more: [.chough/bugs/](../../.chough/bugs/)
