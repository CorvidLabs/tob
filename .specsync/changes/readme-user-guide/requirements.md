# Requirements — readme-user-guide

## Acceptance criteria
1. README.md is written for users: install (fledge or plain swift build + install),
   optional setup per feature, and everyday use — every invocation is `tob …`,
   with zero `swift run` occurrences.
2. Developer material (build, test, dependencies, project layout, CI) lives in
   docs/DEVELOPERS.md; agent material (model team, Herdr spawning, reviews,
   quests, memory, Pi) lives in docs/AGENTS.md.
3. Every README link resolves to an existing file; no non-English text.
4. No code changes; `swift build` stays green.
