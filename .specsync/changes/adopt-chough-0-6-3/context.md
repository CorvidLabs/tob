---
change: adopt-chough-0-6-3
artifact: context
---

# Context

Leif decided on 2026-11-21 to lead the adoption of Chough 0.6.3 in the tob repo
(release branch 0.1.0, work branch `chore/adopt-chough`). The intent was already
captured and approved as written (`INTENT.md`, the project's HI criteria file,
family TOB, criteria
TOB-1..TOB-9). Contracts are one SpecSync spec per module: core, omlx, dashboard,
image, pi, vault, package — with Leif's standing rules as SHALLs in vault
(agents never read or write `people/`) and package (dependencies are
`git@github.com:` URLs pinned to exact tags). `tob vault` and `tob image 3d` are
not on this branch and arrive later as their own Chough changes.

A session picking this up mid-flight needs to know:
- This Mac's host name is "tob", so chough refuses any record key containing it
  (`refused:leak`). Session key is `ship-010`; change ids must avoid "tob".
- Two conflicts were found while drafting the contracts and are recorded as open
  questions on the session; Leif decides them, not this change:
  1. The notes command reads his personal vault (the vault in his home
     directory), which under the
     one-vault design becomes `people/leif`, contradicting REQ-vault-5. Options:
     retire `tob notes` into `tob vault`, or make it refuse when run by an agent.
  2. `tob status`, `tob doctor` and `tob notes read <missing>` exit 0 on failure,
     contradicting TOB-6. The contracts record today's behaviour; any fix is a
     later change.
- The drafting method: Qwen3.8 (writer) drafted the 7 contracts from the code,
   Flint (worker) mapped the tests; both worked in their own clones of this
   branch and their commits were fast-forward merged here.

<!-- Completed 2026-11-22 before approval. -->