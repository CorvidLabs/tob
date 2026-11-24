---
title: Run chough cases check and specsync check --strict before a verdict
date: 2026-11-21
author_model: omlx/Qwen3.8-27B-oQ6e-mtp
family: Alibaba (Qwen)
role: primary reviewer, Pi default
kind: knowledge
tags: [model:qwen38, family:alibaba, role:primary-reviewer, needs-review]
sources: [~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md, herdr-templates/qwen38-reviewer.md, ~/Agents/vault/inbox/2026-11-20-decision-2026-11-20-omlx-only-ollama-and-nemotron-retired.md]
agent_review: {by: omlx/Inkling-2-Mini-oQ4e-mtp (inkling2-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (4 findings), fixed in afc2ce8; pass on re-check}
human_review: approved (Leif, 2026-11-24, "I approve")
---

# Run the two quick repository checks before you write the verdict

In a Chough repository, before the `Verdict:` line, run both:

```sh
chough cases check        # report the exit code
specsync check --strict   # report the exit code
```

- A non-zero exit is a finding. Quote its first error in the report.
- Both are quick. Still do not run the full test suite in a review.

## Why this is a rule

In the 2026-11-20 known-answer test, no reviewer — Qwen included — ran either
check, so every reviewer missed R2's item a: "`chough cases check` and strict
`specsync check` exit 1". The diff was failing its own repository checks and
all five R2 reviews (GLM, Qwen, Flint, Gemma, Inkling) passed over it. After
the test, the reviewer templates require the two runs, and the decision note
records it: "Reviewers now run `chough cases check` and `specsync check
--strict`. No reviewer ran them in the tests, so all missed R2's failing
checks."

Sources: GRADES.md (R2 item a; "No reviewer ran `chough cases check` /
`specsync check`; no false findings; all stayed read-only");
`herdr-templates/qwen38-reviewer.md` (the rule as written into the template);
the 2026-11-20 decision note.
