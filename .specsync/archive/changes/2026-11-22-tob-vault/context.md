---
change: tob-vault
artifact: context
---

# Context

Leif decided (2026-11-21, relayed and recorded by the lead): one vault at the home
Vault directory (the one-vault root),
managed by `tob vault` — `agents/` holds the agent notes and is its own git repo;
`people/<name>` holds human notes, linked or new. Agents never read or write
`people/`. `tob notes` is retired into `tob vault` ("Retire it into tob vault
(Recommended)", recorded on session ship-010).

A session picking this up mid-flight needs to know:

- The implementation already exists and is verified on branch `feat/tob-vault`
  (head e5b7d9c, 22 VaultTests) in the worker clone the lead named; it was reviewed
  by Qwen and GLM and every finding was fixed. This change merges it into
  `chore/vault-change` and then removes what Leif retired.
- `feat/tob-vault` still contains `tob notes` and `ObsidianClient`; removing them is
  part of this change. `ObsidianClient` is also used by `tob context` (the briefing's
  recent-notes section and `context search`), so `tob context` changes too — pending
  Leif's answer on which way (see Open questions in the plan).
- Leak guard: this Mac's host name is the same word as the project name; record keys
  avoid it where the tool refuses them (change id `tob-vault` was accepted).
- Criteria served: TOB-8 (one command each), TOB-2/TOB-6 (stable output, non-zero
  exits), TOB-9 (tested real paths); REQ-vault-5 carries the `people/` rule.

<!-- Completed 2026-11-22 before approval. -->