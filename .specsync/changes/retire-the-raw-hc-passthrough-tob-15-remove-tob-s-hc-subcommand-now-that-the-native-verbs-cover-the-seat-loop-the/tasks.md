---
change: retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the
artifact: tasks
---

# Tasks

- [x] Session `2026-12-17-q-14-3` active with TOB-15 bound; repo AGENTS.md
      files read; `chough next --environment local` run and its Run line
      (`chough doctor --fix`) done before the first edit; the unfinished-
      archive finding for the prior session recorded as residue (its archive
      copy is committed at HEAD; the leftover runtime folder is gitignored by
      design and cannot be committed without `-f`).
- [x] Native change created and interviewed; `deltas/core.md` written
      (## Removed REQ-core-11; ## Modified REQ-core-1, REQ-core-9,
      REQ-core-14); artifacts complete; `chough change ready` clean (exit 0,
      "Nothing is missing."); the change bound with `chough checkpoint
      --native-change <id>`.
- [x] `struct Hc` deleted from `Sources/tob/Commands/Harness.swift`; the
      `HcRetirement` refusal seam added in its place (pure `refusal(for:)`,
      throwing `refuseIfNamed(_:)`, one stderr line, `ExitCode(1)`).
- [x] `Sources/tob/Tob.swift`: `Hc.self` dropped from the subcommand list;
      the one-line intercept added in `main()`; the root discussion updated;
      the `guide models` launch block rewritten to `tob harness run <seat>`
      with the retirement line; file ≤ 800 lines (lint clean: every file
      under 800).
- [x] `Tests/TobKitTests/TobHelpSurfaceTests.swift` drops `Hc.self`; new
      `Tests/TobKitTests/HcRetirementTests.swift` (seam, real-binary refusal
      against a recording fake `hc`, `parseAsRoot` throws, root help clean,
      no-XP-on-refusal): 6 tests, 0 failures.
- [x] Docs moved off `tob hc`: README.md, docs/AGENTS.md (+ the step-7
      residue declaration), docs/MODELS.md, docs/DESIGN-harness-layer.md,
      docs/DESIGN-party-layer.md, herdr-templates/glm53-orchestrator.md.
- [x] `changelog.d/2026-12-17-q-14-3-retire-hc-passthrough.md` and
      `.chough/cases/core.hc-retirement.cases.toml` written; `chough cases
      check` green (exit 0, valid: true).
- [x] Checks with real exit codes: `swift build` 0; full `swift test` 0
      (906 tests, 1 skipped, 0 failures, 170.4s); `fledge run lint` 0 ("lint:
      clean — every file under 800 lines"); `chough cases run
      TC-core-hc-passthrough-retired` green (outcome: passed, exit 0,
      observation `2026-12-17-tc-core-hc-passthrough-retired`); manual
      real-path run of the built binary (`tob hc ls` and `tob hc -- --help`
      each exit 1 with the plain refusal line; `tob --help` no longer renders
      the retired abstract; `tob guide models` teaches `tob harness run`);
      `chough change check --no-commit` cannot run while the change is draft
      (exit 1: "expected approved or implementing or verifying") — leaving
      draft is the human scope gate this worker stops at, so the check is
      queued for after Leif's approval and `chough change start`.
- [x] One honest commit on `feat/tob-retire-hc-passthrough` (eea30c2,
      orchestrator-verified: build 0, lint clean, HcRetirementTests 6/6,
      case TC-core-hc-passthrough-retired green, real binary refuses
      `tob hc ls` exit 1); stopped at the human scope gate — no gate opened
      or closed by the worker, no approval recorded by the worker. Leif
      approved the scope 2026-12-17 07:04 America/Denver (pi chat session
      01a281a3, structured interview answers, relayed by the orchestrator);
      residue migration (scripts/live-suite.sh, fledge.toml [tasks.hc])
      approved to follow in this session's work.
