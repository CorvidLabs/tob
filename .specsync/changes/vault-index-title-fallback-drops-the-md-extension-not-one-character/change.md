---
id: vault-index-title-fallback-drops-the-md-extension-not-one-character
state: verifying
type: feature
base_commit: c439d774990d1b45c75cbc2e3f60ef5c162b0db6
---

# Vault index title fallback drops the .md extension, not one character

## Intent

Vault index title fallback drops the .md extension, not one character

## Affected Canonical Specs

- `vault`

## Acceptance Criteria

- A note file without a front-matter title is listed in agents/index.md by its file name without the trailing .md extension (inbox/2026-11-25-hello-world.md indexes as 2026-11-25-hello-world), never truncated to 2026-11-25-hello-world.m; notes with a front-matter title are indexed unchanged; a new unit test covers the fallback on the real title function, and the existing VaultTests stay green.

## No-spec Rationale

Not applicable
