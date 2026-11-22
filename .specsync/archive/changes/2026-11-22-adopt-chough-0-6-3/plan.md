---
change: adopt-chough-0-6-3
artifact: plan
---

# Plan

## Approach

Adopt Chough 0.6.3 as tob's workflow without touching product code:

1. Scaffold SpecSync contracts for the 7 modules Leif named (core, omlx, dashboard,
   image, pi, vault, package) and fill each `requirements.md` (Qwen3.8 writer) and
   `testing.md` (Flint worker) from the code as it behaves today. Both of Leif's
   standing rules are SHALLs: vault REQ-vault-5 (agents never read or write
   `people/`) and package REQ-pkg-3 (dependencies are `git@github.com:` URLs pinned
   to exact tags).
2. Run `specsync change adopt` (workflow-v2 baseline) and `chough init` with the
   objective "Ship tob 0.1.0 under Chough", intent scope TOB, all 7 modules and
   hosts openai + claude. The session key is `ship-010` because chough refuses
   record keys containing the host name ("tob" is this Mac's host name); the
   objective text itself is stored verbatim.
3. Add `.chough/sessions/`, `.chough/archive/` and `.chough/bugs/` to
   `verification_ignored_paths` in `.specsync/sdd.json`, as chough init's
   `records_in_verification` note directs, and commit all records.

## Out of scope

- Any product code change, including the two conflicts found during drafting:
  (1) `tob notes` reads Leif's personal vault (the vault in his home
  directory), which under the
  one-vault design becomes `people/leif`, contradicting REQ-vault-5 — Leif decides
  what happens to `tob notes`; (2) `tob status`, `tob doctor` and
  `tob notes read <missing>` exit 0 on failure, contradicting TOB-6. The contracts
  record today's behaviour; fixes become their own changes.
- `tob vault` and `tob image 3d` (not on this branch; they arrive later as Chough
  changes).

## Steps

1. Scaffold and draft the 7 module contracts and test maps (done, commits
   fbb9245..dffd25e).
2. `specsync change adopt` (done, commit 70c82bd).
3. `chough init` with objective, scope, modules, hosts (done, commit 32a16d9).
4. Fill this change's artifacts and pass `chough change ready adopt-chough-0-6-3`.
5. Scope gate: the human approves this adoption slice.

## Risks

- The `tob`/host-name collision: chough refuses record keys containing the host
  name, so ids must avoid "tob" (session key `ship-010`, change id `adopt-chough-0-6-3`).
- Helper drafts could drift from real behaviour; mitigated by binding every
  requirement to observed code and every test entry to a real suite.

## Constraints consulted

- Leif's decisions of 2026-11-21 (lead relay): intent approved as written; one
  contract per module; vault and package carry his two standing rules; the first
  session's objective is fixed.
- The project's HI criteria file, family TOB, criteria TOB-1..TOB-9.

<!-- Completed 2026-11-22 before approval. -->