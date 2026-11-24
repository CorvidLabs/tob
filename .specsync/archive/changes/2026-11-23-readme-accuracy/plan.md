---
change: readme-accuracy
artifact: plan
---

# Plan

## Approach

1. Rewrite the `~~chough / specsync / hi~~` struck-through note as plain
   bold text, keeping the same instruction.
2. Drop the stale "#22 being fixed" parenthetical; state what
   `list-models` does now (prints `installed: yes/no` per model).
3. Add a `tob quest` section beside the other subcommands, matching
   docs/QUEST.md, and link it.
4. Fix "The team goes down to three models after today's tests (#23)"
   to a dated sentence.
5. Add Quest.swift, ComfyUI.swift and Dashboard.swift to the project
   layout's TobKit list.

## Out of scope

docs/ beyond the README link, the CHANGELOG, any contract text, and the
unpushed main commits (this branch starts from local main; nothing is
pushed without Leif).

## Steps

As above, then the repo's docs checks (fledge run lint; any docs test),
then the change's check lane.

## Risks

Minimal: prose only.

## Constraints consulted

FLOW-18 (docs say what current main does); docs/QUEST.md's command
list.
