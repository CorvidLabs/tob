# Lesson bundle: adopt-chough-0-6-3

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Adopt chough 0.6.3
- **Kind**: Operations
- **Paths**: .specsync/sdd.json, .specsync/changes/, .chough/README.md, .chough/cases/, .agents/skills/chough-workflow/, knowledge/, .gitattributes
- **Acceptance**: chough skill status reports the installed bundle current for the openai and claude hosts; specsync check passes for all 7 module specs with SDD enabled; .specsync/sdd.json lists .chough/sessions/, .chough/archive/ and .chough/bugs/ in verification_ignored_paths; chough next reads native SpecSync state for session ship-010 with no refusal

## Evidence

- Verification commit: `c3b36fb87c86db42e117ac6abf80825c2e97e5e7`
- Base commit: `32a16d93da6158e42178909779296fe96a91f20d`
- Verified by: `specsync check (no spec in scope)`

## From the change's context.md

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

## From the change's design.md

# Design

Not applicable: this change installs workflow records and tooling. No visuals or
interactions change.

<!-- Completed 2026-11-22 before approval. -->

## From the change's testing.md

# Testing

This change alters records and tooling only, so verification is structural:

- `specsync check` — all 7 module specs must pass (observed: 7 passed, 0 failed,
  file coverage 11/11, LOC coverage 3334/3334, on commit dffd25e).
- `specsync change check adopt-chough-0-6-3 --commit` — the change's own gate.
- `chough skill status` — the installed bundle must be current for openai and claude.
- `chough next` / `chough status` — must read native state without refusal.
- `chough doctor` — no debt that blocks a fresh worktree from entering Chough.

No product test suites are affected; `swift build`, `swift test` (26/26) and
`fledge run test-pi` (30/30) were run by the test-mapping worker only to ground
the module testing.md files and are not evidence for this change.

<!-- Completed 2026-11-22 before approval. -->

## Where these lessons go

This change declared no affected specs, so there is no module context to fold into.
