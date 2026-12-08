---
change: retire-the-astra-and-fable-advisor-seats-req-core-45-names-the-active-advisor-seats-instead-of-the-fixed-trio-astra-gpt
artifact: context
---

# Context

corvid-agent's review of PR #79 blocked on the REQ-core-45 conflict. Leif's
correction: astra is GPT and fable is Claude (subscription seats, both auths
not_ready); the config-home template files had drifted to local-model
commands during the auth gap, which is why this morning's verification note
wrongly called them local.
