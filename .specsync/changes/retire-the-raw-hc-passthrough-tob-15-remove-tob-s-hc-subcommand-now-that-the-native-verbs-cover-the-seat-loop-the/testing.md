---
change: retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the
artifact: testing
---

# Testing

Method: the real built binary (`builtTobExecutable(anchor:)`, the
WordingDriftTests/ProviderKeysTests lookup) run the way a user runs it, against
a fake `hc` that records its argv (the NativeVerbsTests fake-hc pattern) so
"never forwarded" is proven by the fake's silence, not by assertion alone. The
refusal seam is pure over argv (the `interceptUsageClaim` testing pattern), and
the tree change is proven through `Tob.parseAsRoot`, which is the parse the
real entry point calls. No mock-server harness, no RPC double.

Coverage:

- `Tests/TobKitTests/HcRetirementTests.swift` (new): the refusal line names
  `tob agent`, `tob task`, `tob harness run` and is nil for every other argv
  (seat verbs, `hcp`, empty); the real binary exits 1 on `tob hc ls`, `tob hc`,
  `tob hc -- --help` and `tob --as <seat> hc ls` with the plain line on stderr,
  empty stdout, and the fake `hc` never invoked (argv log absent);
  `Tob.parseAsRoot(["hc", ...])` throws — the registered tree no longer carries
  `hc` (fails before the change: the struct parsed); the root help no longer
  renders the retired abstract; a refused claimed invocation writes no
  `usage:hc` ledger row (the intercept exits before the XP pay site).
  Recorded run: 6 tests, 0 failures.
- `Tests/TobKitTests/TobHelpSurfaceTests.swift`: the registered-surface list
  drops `Hc.self` (the help==registered-surface property keeps holding).
- Unchanged and expected green: `NativeVerbsTests` (the replacement surfaces),
  `WordingDriftTests` (the guide's seat-name pins survive the launch-block
  rewrite; the front-door doc pins), the `agent status` fake-hc tests in
  `TobCommandTests` (HcClient consumers untouched), `HarnessRealPathTests`
  (HerdrHarness untouched, honest-skip without hc).
- Full suite: `swift test` — 906 tests, 1 skipped, 0 failures (170.4s),
  exit 0; recorded in tasks.md.
- `fledge run lint` (file/complexity ceilings; Tob.swift must stay ≤ 800).
- Case: `.chough/cases/core.hc-retirement.cases.toml` binds
  `swift test --filter HcRetirementTests`; `chough cases check` exit 0
  (valid), `chough cases run TC-core-hc-passthrough-retired` outcome: passed
  (exit 0, observation `2026-12-17-tc-core-hc-passthrough-retired`).

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-9 | `swift test` full suite 906/0 at eea30c2 and the real binary, orchestrator-verified 2026-12-17: `tob guide` still lists the four topics (hi, specsync, chough, models) and states tob does not forward chough/specsync/hi; `tob guide models` prints the orchestra summary with the seated templates and the launch block teaching `tob harness run <seat> "<task>"`, carrying the line that the raw `hc` passthrough is retired (hc stays installed for the surfaces that remain on it) and the pointer to `tob omlx status` and `docs/MODELS.md`. Pinned by the TobHelpSurfaceTests/guide coverage in the suite. |
