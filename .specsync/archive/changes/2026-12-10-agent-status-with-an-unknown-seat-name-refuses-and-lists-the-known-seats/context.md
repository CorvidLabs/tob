---
change: agent-status-with-an-unknown-seat-name-refuses-and-lists-the-known-seats
artifact: context
---

# Context

Grok dogfood round 3 (v0.6.0 report, minor 2): `tob agent list` and
`tob agent flint` exit 0 and render the whole roster — an unknown or
typoed seat name is silently accepted. Leif picked this as the small
feature to build together through the full lifecycle (pi chat structured
interview, 2026-12-10). Behavior contract: TOB-6 (every failure exits
non-zero with a plain message that says what to do next). Verbs
(status/send/stop/do as the consumed token) must keep rendering the roster.
