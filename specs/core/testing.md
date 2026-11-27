---
spec: core.spec.md
---

# Core — testing

## Automated tests

The real automated tests that exist today for the core module (branch `chore/adopt-chough`):

- No dedicated XCTest suite exists for the core module today. `Tests/TobKitTests/` contains only `DashboardTests.swift`, `ImageModelsTests.swift`, and `OmlxTests.swift`; none of them covers the core command handlers in `Sources/tob/Tob.swift` (REQ-core-1 … REQ-core-13) or the shell-out clients (`Shell`, `ChoughClient`, `SpecSyncClient`, `HcClient`) and `HumanIntentClient` (REQ-core-14, REQ-core-15). No automated test gives evidence to the core command contracts today.

The automated checks that do exist today run in CI (`.github/workflows/ci.yml`):

- the "Build" step runs `swift build`, compiling the core sources and TobKit under the Swift 6 language mode with StrictConcurrency (REQ-core-1);
- the "Test" step runs `swift test`, which compiles and runs the `TobKitTests` target (compile-level evidence for the module's contracts);
- the "Run `tob env`" step runs `swift run tob env`, a smoke of the `env` handler and the TobKit summaries (REQ-core-2, REQ-core-10);
- the "Run doctor (local project only)" step runs `swift run tob doctor || true`, a smoke of the doctor handler, the chough/specsync clients and the status renderer (REQ-core-5, REQ-core-6, REQ-core-14).

Automated coverage of the module's REQ ids (`REQ-core-1` … `REQ-core-15`):

- REQ-core-1 — **not covered** by an automated test (subcommand set, version, and forwarding contract have no automated test).
- REQ-core-2 — covered only by the CI smoke `swift run tob env`; no unit test.
- REQ-core-3 — **not covered**.
- REQ-core-4 — **not covered**.
- REQ-core-5 — covered only by the CI doctor smoke; no unit test.
- REQ-core-6 — covered only by the CI doctor smoke; no unit test.
- REQ-core-7 — **not covered**.
- REQ-core-8 — **not covered**.
- REQ-core-9 — **not covered**.
- REQ-core-10 — covered by unit tests in `TobKitTests/TobCommandTests.swift` (resolver order: env override, PATH fall-through, home-resolved fallbacks; bounded marker scan: discovery, exact-depth-4 hit, depth-5 miss) plus the CI env smoke.
- REQ-core-11 — **not covered**.
- REQ-core-12 — **not covered**.
- REQ-core-13 — **not covered**.
- REQ-core-14 — covered only by the CI doctor smoke; no unit test for `Shell.run` stream/exit-code separation.
- REQ-core-15 — **not covered**.

## Manual QA

Short concrete flows, tied to the REQ ids:

- [ ] `swift run tob --version` → `0.3.1`; `swift run tob --help` → abstract plus one line per subcommand, each with its own `--help`; the top level states that `tob hc` forwards to Herdr Core and that `chough`, `specsync`, and `hi` are not forwarded (REQ-core-1).
- [ ] `swift run tob env` → `🍎 TobKit v0.2.0`, canonical paths, orchestra block (REQ-core-2, REQ-core-10).
- [ ] `swift run tob projects` → `📁 Workspace projects (root: …)` plus `• <name>  (<kind>)  [tags]` lines (REQ-core-3).
- [ ] `swift run tob status` → `📋 Workspace status` … `🏁 workspace status complete`; no-open-session hint muted (REQ-core-4, REQ-core-6).
- [ ] `swift run tob doctor` → `═══ Tob doctor — <root name> ═══` … `═══ doctor complete ═══` (REQ-core-5).
- [ ] `swift run tob context remember … --domain work` → recall, list-domains, briefing (REQ-core-7).
- [ ] `swift run tob notes list` / `read` / `append` (REQ-core-8).
- [ ] `swift run tob guide` and the unknown-topic line (REQ-core-9).
- [ ] `swift run tob hc ls`; failing `swift run tob hc read stopped-terminal` exits non-zero (REQ-core-11).
- [ ] `swift run tob voice list-voices`, `speak`, `generate` setup hint (REQ-core-12).
- [ ] `swift run tob log -l warning "x"`; `swift run tob state` (REQ-core-13).

## Gaps

REQ ids with no automated or manual QA coverage yet:

- REQ-core-14 — no automated unit test for `Shell.run` stream/exit-code separation and no manual QA flow executed for the client cwd behaviour.
- REQ-core-15 — no automated test and no manual QA flow for the Human Intent client.
