---
change: fix-q1
artifact: context
---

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