---
change: the-board-renderer-renders-tob-s-own-command-output-as-a-quest-board-tree-characters-status-glyphs-glanceable
artifact: context
---

# Context

<!-- What led here: the problem, and how it was noticed. -->

<!-- What a session picking this up mid-flight needs to know: constraints,
     prior attempts, anything already ruled out. -->

# Context

- TOB-18 (merged intent, PR #135): the orchestrator's hand-rendered quest board — tree
  characters, status glyphs, worker/status per line, rebuilt fresh from the ledger — is
  the bar for tob's own terminal UI.
- Quest line: q-18-1 (this change, quest list) → q-18-3 (agent status/agents view) →
  q-18-4 (dashboard quests card).
- The renderer is TobKit-side so the dashboard and future commands share one vocabulary.
