---
change: release-0-3-1-prep
artifact: testing
---

# Testing

## Planned verification

- `swift test` (full suite) — real counts after the run.
- Unscoped `specsync check` (no `--spec`) — must exit 0 once the duplicate ownership is
  removed; this is the check q-1 could not clear.
- Live: `swift build && .build/debug/tob image statsu` must fail with a usage error and
  queue nothing; `tob --version` → `0.3.1`; `tob env` → `TobKit v0.3.1`; then
  `tob image generate --backend comfyui --model sdxl-turbo --timeout 300 --out <tmp> -- "a red cube"`
  must still save a PNG (the explicit-subcommand path is unchanged).
- Grep for stale `0.3.0` version strings in the files this change declares.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-image-9 | Worker commit 33a406f removes `defaultSubcommand: GenerateImage.self`; `testImageUnknownSubcommandFailsInsteadOfFallingThroughToGenerate` fails the parse for `tob image statsu` (verified to fail with the old default in place), `testImageGenerateSubcommandStillResolvesWhenDefaultIsDropped` pins the explicit path. Live with the built binary: `.build/debug/tob image statsu` → `Error: Unexpected argument 'statsu'`, exit 64, nothing queued; `.build/debug/tob image generate --backend comfyui --model sdxl-turbo --timeout 300 --out /tmp/q1-out -- "a red cube"` still saved `/tmp/q1-out/20261123-003019-a-red-cube-comfyui.png`, exit 0. |
| REQ-core-1 | `Tob.swift` version literal `0.3.1`; live `.build/debug/tob --version` → `0.3.1`; `testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch` pins both literals and their agreement. |
| REQ-package-5 | `TobKit.swift` version `0.3.1`; live `.build/debug/tob env` → `TobKit v0.3.1` (was `v0.2.0` on 0.3.0); same version-agreement test. |

## Results

### Worker verification (re-run by the orchestrator, 2026-11-23)

- Worker commit 33a406f: `swift test` → `Executed 121 tests, with 0 failures`, exit 0
  (118 + 3 new: two command-contract tests, one version-agreement test).
- Orchestrator re-run after the CHANGELOG/README edits: `Executed 121 tests, with 0
  failures (0 unexpected) in 29.549 (29.559) seconds` — exit 0.
- Unscoped `specsync check` (no `--spec`): **exit 0 — `7 specs checked: 7 passed, 60
  warning(s), 0 failed`** — the q-5 duplicate-ownership failures are gone (this is the
  check q-1 could not clear).
- Live (built binary): `tob image statsu` → usage error, exit 64, nothing queued;
  `tob --version` → `0.3.1`; `tob env` → `TobKit v0.3.1`; one live generation
  (sdxl-turbo) still saved a real PNG, exit 0.
- CHANGELOG.md has the 0.3.1 section; README.md states Version 0.3.1. Stale `0.3.0`
  QA-expectation lines in specs/core/testing.md and specs/package/testing.md were found
  by the checker and corrected to `0.3.1`; no other stale `0.3.0` outside history/archives.