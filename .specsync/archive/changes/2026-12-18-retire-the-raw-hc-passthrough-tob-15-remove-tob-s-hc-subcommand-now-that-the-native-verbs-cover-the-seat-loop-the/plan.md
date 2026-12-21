---
change: retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the
artifact: plan
---

# Plan

## Approach

Remove the passthrough, keep the door honestly closed. `struct Hc` (the argv
forwarder) and its registration in `Sources/tob/Tob.swift` are deleted, so `hc`
vanishes from the registered tree and from `tob --help`. Because docs, scripts
and the house AGENTS.md outside this repo still cite `tob hc` (the dispatch
task's grep test, inventory step 8's deferred updates), `Tob.main()` gains a
one-line intercept — the same pattern as the existing `interceptUsageClaim` and
`wantsVersionFlag` seams — that answers an invocation whose first token is `hc`
with one plain refusal line on stderr naming the replacement verb family (`tob
agent`, `tob task`, `tob harness run`) and exit 1, before ASP parses and before
the XP pay site. The refusal seam (`HcRetirement.refusal(for:)` /
`refuseIfNamed(_:)`) lives in `Sources/tob/Commands/Harness.swift` where
`struct Hc` lived, pure over argv so the real entry point is testable; it never
touches `HcClient` or the `hc` binary. The `hc` binary dependency stays:
HerdrHarness, AgentsLive, PartyDps, Dashboard and the `tob env`/`tob doctor`
probes are untouched. `tob guide models` stops teaching `tob hc run` and teaches
`tob harness run <seat>` per roster member (template named), with the retirement
line. Docs that teach `tob hc` (README.md, docs/AGENTS.md, docs/MODELS.md,
docs/DESIGN-harness-layer.md, docs/DESIGN-party-layer.md,
herdr-templates/glm53-orchestrator.md) move to the native verbs; the q-14-1
inventory step 7 residue (attach, keys, machine, file --on, server/update/
connect/schema, events, keep, put, label, `exec --on` stay on `hc` directly) is
declared in docs/AGENTS.md.

## Out of scope

- The `hc` binary and its consumers: HcClient, HerdrHarness, AgentsLive,
  PartyDps, Dashboard, the herdr default backend, the `tob env`/`tob doctor`
  hc probes (inventory: the dependency STAYS).
- `scripts/live-suite.sh` (herdr leg counts through `tob hc -- ls --json`) and
  the `fledge.toml` `[tasks.hc]` lane: live citations this change does not
  rewrite blind — repointing the live suite at a native surface changes what it
  asserts and cannot be verified without live sessions; both are reported as
  residue for the orchestrator/Leif.
- The house AGENTS.md and `~/Vault/agents` notes outside this repo that still
  teach `tob hc run/read/ls` (inventory step 8 — a separate task; the refusal
  line is their migration path until then).
- Historical records that cite `tob hc` as what ran at the time (docs/evidence/,
  CHANGELOG.md, knowledge/journal/, session and change archives) — evidence is
  never rewritten.
- specs/core/testing.md's stale checklist (it already predates this change: it
  claims no core XCTest suite exists) and the REQ-core-1 subcommand list's
  pre-existing drift (`state` listed, `task`/`agents` omitted) — reported, not
  silently rewritten; requirement text changes only through the approved delta.
- The Constraints section of specs/core/requirements.md ("Passthrough commands
  (`tob hc`) propagate the child's exit code") — not a REQ block, unreachable
  by delta; reported.
- `hc attach`, `hc keys` and the other step-7 surfaces (they stay on `hc` by
  Leif's 2026-12-16 decisions).

## Steps

1. Session `2026-12-17-q-14-3` active with TOB-15 bound (done by the
   orchestrator; re-bound at the intent checkpoint); `chough next --environment
   local` run and its Run line (`chough doctor --fix`) done before the first
   edit; the native change created, interviewed and delta'd (this package).
2. Delete `struct Hc` from `Sources/tob/Commands/Harness.swift`; add the
   `HcRetirement` refusal seam in its place (pure `refusal(for:)` + throwing
   `refuseIfNamed(_:)`, stderr line, `ExitCode(1)`).
3. `Sources/tob/Tob.swift`: drop `Hc.self` from the subcommand list, add the
   one-line intercept inside `main()`'s do block, update the root discussion,
   and rewrite the `guide models` launch block to `tob harness run <seat>` with
   the retirement line. File stays at or under the 800-line ceiling.
4. Tests: `Tests/TobKitTests/TobHelpSurfaceTests.swift` drops `Hc.self` from
   the registered-surface list; new `Tests/TobKitTests/HcRetirementTests.swift`
   — the refusal seam (names the three verbs; nil for other argv), the real
   binary refusing `tob hc ls` / `tob hc -- --help` against a fake `hc` that
   records its argv (exit 1, stderr line, empty stdout, fake never invoked),
   `Tob.parseAsRoot(["hc", ...])` throwing (the tree no longer carries `hc`),
   and the root help no longer rendering the old abstract.
5. Docs: README.md (terminal table, quickstart, command table), docs/AGENTS.md
   (spawning section + the step-7 residue declaration), docs/MODELS.md (the
   `tob hc` row and example), docs/DESIGN-harness-layer.md and
   docs/DESIGN-party-layer.md (the two `tob hc` mentions),
   herdr-templates/glm53-orchestrator.md (the "`tob hc run` … same command"
   sentence).
6. `changelog.d/2026-12-17-q-14-3-retire-hc-passthrough.md` and
   `.chough/cases/core.hc-retirement.cases.toml` (one case, bound to the new
   test filter); `chough cases check` green, `chough cases run` green.
7. Checks: `swift build` 0, full `swift test` 0 failures, `fledge run lint` 0
   (PATH export for fledge), `chough change check --no-commit`, one commit.
   Stop at the human scope gate — no gate opened or closed, no approval
   recorded by the worker.

## Risks

- An agent (or Leif) following the out-of-repo house docs types `tob hc run ...`
  and gets the refusal instead of a launch. Mitigation: the refusal names the
  replacement verbs and the `hc` binary itself still runs the same arguments
  directly (the house rule's primary form is `hc run --bg ...`; `tob hc run` was
  the alias). Inventory step 8's doc update is the follow-up.
- `scripts/live-suite.sh`'s herdr leg and the `fledge.toml` `[tasks.hc]` lane
  now hit the refusal. Mitigation: declared out of scope above, reported with
  the exact lines; the refusal is visible and points at the fix, and the live
  suite already degrades honestly on runners without `hc`.
- `Sources/tob/Tob.swift` sits at 799/800 lines. Mitigation: the intercept is
  one line, the refusal seam lives in Harness.swift (277 lines), and `fledge
  run lint` is run before the commit.
- The REQ-core-1 list keeps its pre-existing drift (`state`, missing `task`/
  `agents`). Mitigation: the delta says so in its own text; the report names it
  for a separate spec-cleanup change.

## Constraints consulted

- hi/tob.md TOB-15 (Leif 2026-12-11) — the criterion; "removed from tob
  entirely, never a fallback".
- /tmp/q14-inventory/INVENTORY.md steps 5-8 (q-14-1) — the removal plan, the
  residue declaration, the deferred out-of-repo doc updates.
- specs/core/requirements.md REQ-core-1, REQ-core-9, REQ-core-11, REQ-core-14
  — the requirements the delta removes/modifies; the Constraints section's
  passthrough clause (reported, unreachable by delta).
- tools/lint_limits.py — 800-line file ceiling, complexity-15 ceiling, empty
  KNOWN_BREACHES ("never add to this dict").
- TOB-2/TOB-6 (plain refusals, non-zero exit), TOB-10/REQ-core-41 (a refusal
  pays no XP), q-14-2's REQ-core-63/64 (the replacement surfaces).
- The dispatch task (q-14-3): removal targets, the shim-vs-removal preference
  and its grep test, the check list, the stop-at-the-gate rule.
