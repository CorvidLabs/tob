---
change: migrate-the-tob-hc-residue-in-house-tooling
artifact: plan
---

# Plan

## Approach

Repoint the two session-count call sites in `scripts/live-suite.sh` from the
retired `tob hc -- ls --json` to the native `tob agents --json`, and adapt the
jq filter to the real output shape (verified against `.build/debug/tob agents
--json`: one sorted-key object with an `agents` array of live sessions, each
with `address`, `finished`, `name`, `source`, `state` — finished terminals
only with `--all`, so the default view matches the old `hc ls` live-terminal
semantics). The filter changes only the array field: `.terminals[]?` becomes
`.agents[]?`; `name`/`address` are unchanged. The herdr leg's before/after
count keeps the same meaning (live sessions whose name starts with the run's
session-tag prefix). Delete the whole `[tasks.hc]` lane block from
`fledge.toml` and update the section comment that said "Only `hc` (Herdr Core)
is forwarded by `tob`" — nothing is forwarded anymore.

The fake `tob` stand-in in `Tests/TobKitTests/LiveSuiteSmokeTests.swift` is
updated to mirror the retired real binary: the `hc` case is dropped (the real
`tob` refuses `hc`) and an `agents` case returns the real `--json` shape
(`{"agents":[]}` in the empty state). Two new tests pin the migration: the
suite's recorded argv must carry `agents --json` and never `hc -- ls`, and the
suite's embedded jq expression must count the agents shape (1 for one tagged
session) and still answer 0 for the legacy terminals shape (the old input
keeps working).

## Out of scope

- The `hc` binary, its consumers (HcClient, HerdrHarness, AgentsLive,
  PartyDps, Dashboard) and the herdr default backend — untouched.
- The rune leg of the live suite — it never used `tob hc`; the process-tag
  scan stays.
- Other `tob hc` citations outside scripts/ and fledge.toml (research notes,
  historical CHANGELOG entries, agent blog posts, the stale lines in
  specs/core/testing.md and the Constraints section) — reported, not rewritten.
- The README and other docs — no user-facing surface changes in this
  migration.

## Steps

1. Run `chough next --environment local`; create this native change in the
   active session 2026-12-17-q-14-3, declaring
   `scripts/live-suite.sh`, `fledge.toml` and
   `Tests/TobKitTests/LiveSuiteSmokeTests.swift`.
2. Verify the real shape of `tob agents --json` with the debug build.
3. Repoint the two call sites in `scripts/live-suite.sh` and adapt the jq
   filter; update the two comments that describe the count source.
4. Delete the `[tasks.hc]` lane from `fledge.toml`; fix the stale section
   comment.
5. Update the fake `tob` in the smoke tests and add the two new tests.
6. Run `swift build`, `swift test` (full suite), `fledge run lint`.
7. Run the live-suite count pipeline manually against the real binary (the
   read-only herdr leg).
8. Complete the change artifacts and the delta; `chough change ready` clean;
   `chough change check --no-commit` green; commit.

## Risks

- **Shape drift**: the jq filter is adapted to the shape observed from the
  debug build; if the real `tob agents --json` output differs (fields
  missing or renamed), the count would silently return 0 and the suite's
  before/after assertion could pass vacuously. Mitigated by the new test
  pinning the expression against the real shape and by the manual
  read-only run against the built binary (expects 0 untagged, 1 tagged).
- **Finished sessions**: `tob agents --json` without `--all` lists live
  sessions only, matching `hc ls` — no double-counting of finished
  terminals in the before/after counts.

## Constraints consulted

- TOB-9 (real paths under test; the real `tob` surface is faked only at the
  executable boundary — the fake-`tob` pattern, no mock servers).
- TOB-2/TOB-6 (stable stdout, loud failures).
- House rule: never edit `specs/*/requirements.md` by hand — the requirement
  text moves only through the approved delta that `specsync change check`
  materializes.
- Lint ceilings (files under 800 lines, complexity ≤ 15) — untouched by this
  change.
