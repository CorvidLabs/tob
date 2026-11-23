# Lesson bundle: fix-q1

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Fix q1
- **Kind**: Feature
- **Specs**: image
- **Paths**: Sources/TobKit/ComfyUI.swift, Sources/tob/Tob.swift, Tests/TobKitTests/ComfyUITests.swift, Tests/TobKitTests/ComfyUIFixtures.swift, .chough/cases/image.comfy-backend.cases.toml, changelog.d/2026-11-22-fix-q1-comfyui-graph-fix.md, specs/image/requirements.md, specs/image/history/fix-q1.md
- **Acceptance**: With the ComfyUI queue empty, .build/debug/tob image generate --backend comfyui --model <m> --timeout 300 --out <tmp> -- "a red cube" prints [tob image] saved:, exits 0 and leaves a real PNG for sdxl-turbo, sd15 and sdxl; swift test passes (118 tests, 0 failures) with the graph tested against the captured /object_info fixtures (required inputs present, links to real typed output slots, the pinned links); mutating KSampler.model to ["1",1] or VAEDecode.samples to ["3",0] fails the filtered tests; queuePrompt on HTTP 400 prints one line per node from node_errors and exits 1 (a non-JSON 400 body prints the plain HTTP 400 line); the wait reports timeout, unreachable and HTTP errors as different messages; tob image status decodes system.comfyui_version (live 0.46.0), probes with a 5 s timeout, and an unparseable or empty --server is a usage error, never a silent fallback to 8188; the unscoped specsync check is expected to fail only on the pre-existing q-5 duplicate ownership (recorded verbatim, not fixed here)

## Evidence

- Verification commit: `55a2e27462631460fc74b587d69b3b882490d516`
- Base commit: `bd5f748b4783191aff382becb4d0514897829cb2`
- Verified by: `specsync check --spec core --spec image`

## From the change's context.md

# Context

## What led here

Tob 0.3.0 shipped `tob image generate --backend comfyui`, and the live ComfyUI server
(0.46.0 at 127.0.0.1:8188) rejected every model with HTTP 400 `required_input_missing`:
`model_path` for `DiffusersLoader` (the builder sends `model_name`) and `batch_size` for
`EmptyLatentImage` (nothing sends it). The review that found this is recorded in the
agent vault, `agents/inbox/2026-11-22-tob-0-2-0-and-0-3-0-review-findings.md`; it is
tracked as Tob quest q-1 with subquests q-1-1 … q-1-6 (`tob quest handoff q-1`).

The deeper lesson (vault: `2026-11-22-lesson-tob-comfyui-tests-passed-against-invented-api-shapes`):
the 0.3.0 tests were written against the same invented API shapes as the builder —
hand-typed fixtures (`system."ComfyUI Version"` instead of the server's
`system.comfyui_version`), a `/prompt` stub returning `node_errors` with HTTP 200 where
the real server sends them with 400, and no test of the link wiring (mutating 4 of 8
links passed every test). Fixtures in this change are captured from the live server by
read-only `GET /object_info/<Node>` and `GET /system_stats` and committed as Swift
string literals in a new `Tests/TobKitTests/ComfyUIFixtures.swift`, so `Package.swift`
does not change.

## Constraints and prior findings, each confirmed in the code at bd5f748

- `Sources/TobKit/ComfyUI.swift:933` sends `"model_name"` to `DiffusersLoader`; the live
  `/object_info/DiffusersLoader` requires `model_path`. `:942` builds `EmptyLatentImage`
  without `batch_size`; `/object_info/EmptyLatentImage` requires it.
- `queuePrompt` (`Sources/TobKit/ComfyUI.swift:1784`) calls `validate` first, so an HTTP
  400 throws `httpError` and `node_errors` is never decoded; the command then prints the
  bare `Error: ComfyUI returned HTTP 400: {…}` (TOB-6 wants one plain line naming the
  next action).
- `waitForPrompt` rethrows every poll failure as `timedOut` after 5 consecutive
  failures, so an unreachable server and a slow job share one message.
- `ComfyUISystemStats` (`:1542`) decodes `system."ComfyUI Version"`; the live server
  sends `system.comfyui_version`, so `tob image status` prints `version: null`.
- No `timeoutInterval` is set on probe requests (`perform`, `:1871`); an unreachable
  host hung the status probe 61 s.
- `ComfyUIClient.baseURL(from:)` (`:1642`) falls back to `http://127.0.0.1:8188` on an
  unparseable `--server`, so `--server 'not a url'` silently probes 8188 and says "up".

## Already ruled out

- Editing the existing hand-typed fixtures in place: rejected — the lesson requires
  captured fixtures; the new literal-based file keeps `Package.swift` untouched.
- Changing `Package.swift` to add a fixture resource: rejected by the task dispatch.
- Side quests q-2 … q-6 (quest write races, SIGTERM forwarding, vault read escapes,
  cross-spec ownership, `image 3d` path) are explicitly out of scope; q-5's
  cross-spec `specsync check` refusal is Leif's call, not ours.

## From the change's testing.md

# Testing

## Planned verification

- `swift test` (full suite), real counts recorded below after the run.
- Unscoped `specsync check` (no `--spec`) — expected to surface the cross-spec
  ownership issue (Tob.swift/TobKit.swift owned by `core` and `image`), which is
  side-quest q-5 and Leif's call; the result is recorded verbatim, not fixed here.
- Mutation checks with `swift test --filter ComfyUITests`: `KSampler.model` →
  `["1",1]` and `VAEDecode.samples` → `["3",0]` must each fail; then reverted.
- Live acceptance (q-1-5), run after the tests pass, with the ComfyUI queue confirmed
  empty (`curl -s http://127.0.0.1:8188/queue`) — never cancelling a job we did not
  queue; one model at a time with the freshly built `.build/debug/tob`:

  ```
  .build/debug/tob image generate --backend comfyui --model sdxl-turbo --timeout 300 --out <tmpdir> -- "a red cube"
  .build/debug/tob image generate --backend comfyui --model sd15      --timeout 300 --out <tmpdir> -- "a red cube"
  .build/debug/tob image generate --backend comfyui --model sdxl      --timeout 300 --out <tmpdir> -- "a red cube"
  ```

  Each run must print `[tob image] saved:`, exit 0, and `file <path>` must report a PNG.
  The real commands and output are appended below.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-image-7 | `swift test` 118/0 on 4a18a5f+429c740: graph-fixture cases per model (`testTextToImageGraphMatchesCapturedObjectInfoFixturesSD15/SDXL/SDXLTurbo`) validate every required input from the captured live `/object_info`, typed links to real output slots, and the pinned links (`KSampler.model=["1",0]`, `latent_image=["3",0]`, `VAEDecode.samples=["4",0]`, `SaveImage.images=["5",0]`); `testQueuePromptDecodesNodeErrorsFromHTTP400` (400 + `node_errors` → per-node lines, exit 1) and `testQueuePromptReportsHTTPErrorWhenThe400BodyIsNotAQueueResult` (non-JSON 400 → plain HTTP 400 line); `testWaitForPromptDistinguishesTimeoutUnreachableAndHTTPErrors` pins the three distinct failure messages. Mutations caught: `KSampler.model`→`["1",1]` (6 failures), `VAEDecode.samples`→`["3",0]` (3 failures); reverted green. Live acceptance with an empty queue: sdxl-turbo, sd15 and sdxl each printed `[tob image] saved:`, exited 0 and left a real PNG (512×512, 512×512, 1024×1024) — commands and output above. |
| REQ-image-8 | `swift test` 118/0: `testComfyUISystemStatsDecodesComfyuiVersionKey` decodes `system.comfyui_version` → `0.46.0`, device `mps`, from the captured live `/system_stats` fixture (legacy `"ComfyUI Version"` fallback kept); `testImageStatusServerUsageErrorAndProbeTimeout` pins the 5 s probe request timeout and the usage-error path (`baseURLOrNil` nil for unparseable and empty input). Live with the built binary: `tob image status` prints `version: 0.46.0` (was `version: null` on 0.3.0); `--json` stable; `--server 'not a url'` and `--server ''` exit 1 with the usage line, no 8188 fallback; `--server 127.0.0.1:9` prints the isn't-running line, exit 1. |

## Results

### Worker verification (re-run by the orchestrator, 2026-11-22)

- `swift test` (full suite): `Executed 117 tests, with 0 failures (0 unexpected) in
  29.292 (29.301) seconds` — exit 0. Baseline was 111; the suite grew by 6 net tests.
- `swift test --filter ComfyUITests`: `Executed 37 tests, with 0 failures` (was 31).
- Mutation 1: `KSampler.model` `["1",0]` → `["1",1]` in the builder →
  `Executed 37 tests, with 6 failures` — caught. Reverted; 0 failures again.
- Mutation 2: `VAEDecode.samples` `["4",0]` → `["3",0]` →
  `Executed 37 tests, with 3 failures` — caught. Reverted; 0 failures again.
- Unscoped `specsync check` (no `--spec`): exit 1 — `7 specs checked: 5 passed, 60
  warning(s), 2 failed`. Both failures are the known q-5 cross-spec ownership issue:
  `Source file has duplicate spec ownership: Sources/TobKit/TobKit.swift (also mapped by
  specs/image/image.spec.md)` and the same for `Sources/tob/Tob.swift` (core vs image).
  Nothing else failed; not fixed here — that is side-quest q-5, Leif's call.
- Live status paths with the built `.build/debug/tob` (server up, queue checked):
  - `tob image status` → `ComfyUI is up at http://127.0.0.1:8188 / version: 0.46.0 /
    device: mps`, exit 0 (the version decode fix works against the live server).
  - `tob image status --json` → `{"device":"mps","server":"http://127.0.0.1:8188","up":true,"version":"0.46.0"}`.
  - `tob image status --server 'not a url'` → `[tob image] invalid --server: not a url`,
    exit 1 — usage error, no silent 8188 fallback.
  - `tob image status --server 127.0.0.1:9` → the isn't-running line, exit 1.

### Live acceptance (q-1-5)

`curl -s http://127.0.0.1:8188/queue` before the runs: `queue_running: 0 pending: 0` —
the queue was empty; nothing to wait on and nothing cancelled. Ran one model at a time
with the freshly built `.build/debug/tob` (v0.3.0 tree + commit 4a18a5f):

```
$ .build/debug/tob image generate --backend comfyui --model sdxl-turbo --timeout 300 --out /tmp/q1-out -- "a red cube"
[tob image] saved: /tmp/q1-out/20261122-225131-a-red-cube-comfyui.png
EXIT=0
$ file /tmp/q1-out/20261122-225131-a-red-cube-comfyui.png
/tmp/q1-out/20261122-225131-a-red-cube-comfyui.png: PNG image data, 512 x 512, 8-bit/color RGB, non-interlaced

$ .build/debug/tob image generate --backend comfyui --model sd15 --timeout 300 --out /tmp/q1-out -- "a red cube"
[tob image] saved: /tmp/q1-out/20261122-225137-a-red-cube-comfyui.png
EXIT=0
$ file /tmp/q1-out/20261122-225137-a-red-cube-comfyui.png
/tmp/q1-out/20261122-225137-a-red-cube-comfyui.png: PNG image data, 512 x 512, 8-bit/color RGB, non-interlaced

$ .build/debug/tob image generate --backend comfyui --model sdxl --timeout 300 --out /tmp/q1-out -- "a red cube"
[tob image] saved: /tmp/q1-out/20261122-225151-a-red-cube-comfyui.png
EXIT=0
$ file /tmp/q1-out/20261122-225151-a-red-cube-comfyui.png
/tmp/q1-out/20261122-225151-a-red-cube-comfyui.png: PNG image data, 1024 x 1024, 8-bit/color RGB, non-interlaced
```

Each run printed `[tob image] saved:`, exited 0, and left a real PNG (512×512 for
sdxl-turbo and sd15, 1024×1024 for sdxl — the per-model latent sizes). REQ-image-7's
acceptance run is satisfied live.

### Review follow-up commit 429c740 (re-verified by the orchestrator)

Both reviewers' code findings were sent back to Flint; the follow-up commit fixes the
400-decode fallback (a non-JSON 400 body now prints the plain `ComfyUI returned HTTP
400: <body>` line via validate instead of surfacing a DecodingError), makes
`baseURLOrNil` reject an input empty after trimming (usage error), and removes the
test helper's early return and force-unwrap. Orchestrator re-runs:

- `swift test`: `Executed 118 tests, with 0 failures` — exit 0; `--filter ComfyUITests`:
  `Executed 38 tests, with 0 failures` (cases file counts refreshed 31 → 37 → 38).
- `swift build` + `.build/debug/tob image status --server ''` →
  `[tob image] invalid --server: `, exit 1.
- One live regeneration after the follow-up (`sdxl-turbo`): `[tob image] saved:
  /tmp/q1-out/20261122-230847-a-red-cube-comfyui.png`, exit 0, real 512×512 PNG.

### Review verdicts (q-1-6)

- `glm53-reviewer` (t14k): **pass** — findings: the pre-existing q-5 duplicate
  ownership (medium, not this commit), plus lows resolved by 429c740.
- `qwen38-reviewer` (t14j): **block** — not on the code, which it checked point by
  point and found sound, but on the definition approval in
  `.specsync/changes/fix-q1/approvals.json` being agent-recorded from the dispatch.
  House rules forbid that (a dispatch is never an approval); recorded as a Chough
  blocker. Remediation needs Leif's own action (see the report's waiting-on-Leif
  list).

## Where these lessons go

- `specs/image/context.md`
