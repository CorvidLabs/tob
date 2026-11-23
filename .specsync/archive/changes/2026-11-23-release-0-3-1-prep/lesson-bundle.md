# Lesson bundle: release-0-3-1-prep

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Release 0.3.1 prep
- **Kind**: Feature
- **Specs**: core, image, package
- **Paths**: specs/image/image.spec.md, specs/image/requirements.md, specs/image/history/release-0-3-1-prep.md, specs/core/requirements.md, specs/core/history/release-0-3-1-prep.md, specs/core/testing.md, specs/package/requirements.md, specs/package/history/release-0-3-1-prep.md, specs/package/testing.md, Sources/tob/Tob.swift, Sources/TobKit/TobKit.swift, Tests/TobKitTests/ComfyUITests.swift, Tests/TobKitTests/TobCommandTests.swift, Package.swift, CHANGELOG.md, README.md, changelog.d/2026-11-23-rel-031-release-notes.md
- **Acceptance**: specsync check (unscoped) exits 0 — the duplicate ownership of Sources/TobKit/TobKit.swift and Sources/tob/Tob.swift between core and image is gone; tob image with a non-subcommand argument (e.g. 'tob image statsu') fails with an unknown-subcommand usage error (exit 64) and never starts a generation; tob --version prints 0.3.1 and tob env reports TobKit v0.3.1; CHANGELOG.md and README.md state 0.3.1; swift test passes (121 tests, 0 failures) including the new regression tests; the legacy package requirement heading REQ-pkg-5 is renamed to REQ-package-5 (ID only, content via the delta)

## Evidence

- Verification commit: `cdf0c4f2dbc3eced06caa8d0de8cebf98d4cebbe`
- Base commit: `58e6083e48d0c214e3404136a33af3ca2304ebad`
- Verified by: `specsync check --spec core --spec image --spec package`

## From the change's context.md

# Context

Three decisions Leif approved at once ("yes all yes", 2026-11-23, in the q-1 orchestrator
chat), immediately after quest q-1 was finalized and archived:

1. **q-5 — dedupe spec ownership.** Since commit 84f76d4 (pre-0.3.0), both
   `specs/core/core.spec.md` and `specs/image/image.spec.md` claimed
   `Sources/TobKit/TobKit.swift` and `Sources/tob/Tob.swift`, so every unscoped
   `specsync check` failed with duplicate-ownership errors. This blocked q-1's
   verification recording (recorded verbatim there). Fix: image gives up those two
   files; core keeps them.
2. **Drop the `tob image` default subcommand.** The 0.3.0 agent-safety review (vault:
   `2026-11-22-agent-safety-tob-commands-that-start-work-you-cannot-stop`) showed
   `tob image statsu` starts a real generation with the prompt "statsu" because
   `defaultSubcommand: GenerateImage.self` turns unknown words into prompts. Pi always
   passes `generate` explicitly, so Pi is unaffected; the change protects humans and
   scripts.
3. **Version bump to 0.3.1.** The 0.3.0 review also flagged that `tob --version` said
   0.3.0 while `tob env` reported `TobKit v0.2.0` (two literals drifting). Both move to
   0.3.1 together.

Constraints: quest q-1's dispatch forbade starting side quests, but Leif has now decided
these specific items; the rest of q-2…q-6 (quest write races, SIGTERM forwarding, vault
read escapes, `image 3d` path arg, doctor exit codes) remains untouched. The retired
`~/.local/bin/vault` script was moved to `vault.retired` by the orchestrator at Leif's
instruction (outside this repo). Unscoped `specsync check` must pass after the dedupe —
that is the acceptance gate q-1 could not clear.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
- `specs/image/context.md`
- `specs/package/context.md`
