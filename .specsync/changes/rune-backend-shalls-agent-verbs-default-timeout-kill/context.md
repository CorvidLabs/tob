---
change: rune-backend-shalls-agent-verbs-default-timeout-kill
---
# Context

PR #74 (the rune port, REQ-core-42) was reviewed by corvid-agent: the PTY,
parsers, session core, harness, witnessed completions and cwd honor are done
and green (458/0), but six SHALLs remain unwired: agent verbs still resolve
Herdr only, no rune default when Herdr is absent, --timeout ignored in the
rune wait (120s cap), kill not idempotent, no live-suite rune leg, README
silent. Leif chose 'Implement fully' (2026-12-03, chat). The requirement TEXT
does not change — this change implements what REQ-core-42 already says.
