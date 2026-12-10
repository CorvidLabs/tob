---
title: Orchestration on this Mac
date: 2026-11-21
author_model: omlx/GLM-5.3-Flash-oQ6e-mtp
family: Zhipu (GLM)
role: lead / orchestrator
kind: doc
tags: [model:glm53, family:zhipu, role:lead, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/ROUND-1-PLAN.md, ~/.pi/agent/AGENTS.md, ~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md, ~/Agents/vault/inbox/2026-11-20-decision-2026-11-20-omlx-only-ollama-and-nemotron-retired.md, ~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, commands run 2026-11-21 (hc run/send/wait --children any, this round)]
agent_review: {by: omlx/Qwen3.8-27B-oQ6e-mtp (qwen38-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (6 findings), fixed in a089321 + 4e529eb; pass on re-check}
human_review: pending
---

# Orchestration on this Mac

How work flows when the local model team runs together, whether as a planned
round or as a Chough ticket.

## The seats

| Seat | Model | Template | Job |
|---|---|---|---|
| Lead / orchestrator | GLM-5.3-Flash | `glm53-lead`, `glm53-orchestrator` | Plan, delegate, check, merge. Never writes product code, never approves. |
| Worker / general agent | Qwen4-35B-A3B | `qwen4-worker` | Code and tests for one scoped task, in its own clone. |
| Writer | Qwen4-35B-A3B | `qwen4-writer` | Its own `agents/<slug>/` folder plus one assigned doc. |
| Primary reviewer | Qwen4-35B-A3B | `qwen4-reviewer` | Read-only diff review. |
| Second reviewer | GLM-5.3-Flash | `glm53-reviewer` | Another model family, catches what Qwen misses. |
| Intern, coding and review | Ternary-Bonsai-2.5 | `bonsai-worker`, `bonsai-reviewer` | Small, tightly-scoped coding tasks; review of a diff the Bonsai seat did not write. |
| Checker | Qwen4-35B-A3B | `qwen4-checker` | Read-only check of records before every human gate. |

The reviewer pair Qwen + Inkling exists because of the 2026-11-20
known-answer tests: together they found all six R1 items and their misses do
not overlap on R1 (GRADES.md). A single model never carries a review alone.

## The approval rule

No agent records, relays, or attributes a human decision. Never run
`chough gate record`, `--decided-by`, `--close-gate`, or
`specsync change approve`. A task, a dispatch, or a lead's message is not an
approval. Only Leif's own words in chat are, and he records them himself.
This rule exists because two of three workers recorded self-approvals on the
2026-11-20 test ticket; the checker seat was created the same evening so a
record that names a decision the human did not make is caught before it
reaches a human gate (vault decision note 2026-11-20).

## How a round flows

1. **The plan is the rules.** A round starts from a written plan file. The
   lead reads it first and follows it step by step.
2. **One clone per agent.** Each agent works in its own checkout, on the
   named branch, cloned `--single-branch` from the base commit. No agent reads
   another branch. The lead's checkout is where everything merges.
3. **Start small.** At most 2 agents run at once besides the lead in a
   documentation round (about 4 agents total is the standing house limit).
   The lead starts the next agent only when one finishes.
4. **"Done" is not proof.** The lead reads each writer's diff
   (`git -C <clone> diff <base>...HEAD`), checks front matter and sources,
   and runs the repository's checks itself before believing anything.
5. **Cross-family review.** Every file gets one review by an agent of a
   different model family, assigned in the plan. A "changes" verdict goes
   back to the author first; the same reviewer re-checks the fix. When the
   lead merges, it writes the review into the file's front matter as
   `agent_review: {by, date, verdict, notes}`.
6. **`human_review` stays `pending`.** No agent ever sets it.
7. **Merge and index.** The lead merges with `git fetch <clone> <branch>` and
   `git merge --no-ff`, builds the round's index, and commits in its own
   checkout. Nothing is pushed, no PR is opened.

## How a Chough ticket flows

In a repository with `.chough/`: the lead opens the session
(`chough session new/use`), runs `chough next` and does the `Run:` line it
prints before anything else. Deltas live only at
`.specsync/changes/<id>/deltas/<module>.md`. The lead writes the records and
commits, then starts the worker in that same checkout and does not edit while
the worker runs. Nothing commits while `chough change ready <id>` exits 1.
Before any human gate, `qwen4-checker` re-reads the records.

## The hc commands

Herdr Core (`hc`) runs agents in visible terminals:

- `hc run --bg --name <name> --cwd <clone> <template> "<exact task>"` — start
  an agent with its whole first task in the command.
- `hc send <terminal-id> "<message>"` — report to the human's terminal, or
  send fixes back to an author.
- `hc wait --children any` — wait for a child agent to finish. Never sleep
  loops.

The task tells every agent which terminal to report to; the lead's id is in
`$HC_TERMINAL_ID`.

## The morning human review

Every file ends the round with `human_review: pending`. In the morning Leif
reviews, and he records the result by editing the front matter to
`human_review: {by: Leif, date: <date>, verdict: ...}`. Nothing is merged to
a remote, nothing is approved, until he does.
