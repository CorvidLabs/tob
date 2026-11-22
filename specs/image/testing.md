---
spec: image.spec.md
---

# Image — testing

## Automated tests

The real automated tests that exist today for the image module:

- `Tests/TobKitTests/ImageModelsTests.swift` — `ImageModelsTests` (run with `swift test`, also in CI):
  - `testImageModelTableCoversTheBackendRepos` — Swift table names/repos match the seven `MODEL_MAP` pairs in `tools/image-gen.py`, in order (REQ-img-1, REQ-img-6).
- `Tests/TobKitTests/ImageModelsTests.swift` — `ImageModelsTests.testImageModelInstalledReadsTheHuggingFaceCache` — injected cache root: snapshot holding `model_index.json` → installed; empty root → not installed (REQ-img-3).
- `Tests/TobKitTests/ImageModelsTests.swift` — `ImageBackendTests.testResolvePythonPrefersTheImageVenv` — image venv wins; falls back to `/usr/bin/python3` (REQ-img-4).
- `Tests/TobKitTests/ImageModelsTests.swift` — `ImageModelsJSONTests.testImageModelsJSONEncodesASortedModelsEnvelope` — `--json` envelope: sorted, 7 entries, first is `sd15`, byte-identical re-encode, `repo: null` for a repo-less model (REQ-img-2).

Automated coverage of the module's REQ ids (`REQ-img-1` … `REQ-img-6`):

- REQ-img-1 — covered by `testImageModelTableCoversTheBackendRepos`.
- REQ-img-2 — covered by `testImageModelsJSONEncodesASortedModelsEnvelope`.
- REQ-img-3 — covered by `testImageModelInstalledReadsTheHuggingFaceCache`.
- REQ-img-4 — covered by `testResolvePythonPrefersTheImageVenv` (Python resolution only; the missing-script setup-guide path is untested).
- REQ-img-5 — **not covered** by an automated test (the diffusers backend itself needs torch plus a multi-GB model; only the model-table/Python-map agreement is pinned).
- REQ-img-6 — covered by `testImageModelTableCoversTheBackendRepos`.

## Manual QA

Short concrete flows, tied to the REQ ids:

- [ ] `swift run tob image list-models` → seven models in table order; `installed` flags match the HF cache; gated marks exactly flux-dev / qwen-image / qwen-image-2.1 (REQ-img-1, REQ-img-6).
- [ ] `swift run tob image list-models --json` → parses as JSON; re-run and diff — byte-identical on the same machine state (REQ-img-2).
- [ ] `swift run tob image generate "a red circle" --model <installed-model> --out /tmp/tob-img-test` → progress lines, `[tob image] saved: …` names a real file, exit 0 (REQ-img-4, REQ-img-5).
- [ ] Determinism: same prompt + `--seed` → identical image (REQ-img-5).
- [ ] Interpreter choice: image venv preferred, else `PATH` python3, else `/usr/bin/python3` (REQ-img-4).
- [ ] Missing backend: `tob image generate x` prints the setup guide and exits 0 (REQ-img-4).
- [ ] Failure path: backend exits 1 → `image-gen.py exited with status 1 using <python>` and `tob` exits 1 (REQ-img-4).
- [ ] First-run download (un-gated model, e.g. `sd15`) → weights download, generation proceeds locally (REQ-img-6).

## Gaps

REQ ids with no automated or manual QA coverage yet:

- REQ-img-5 — the diffusers backend and its generation behaviour have no automated test; the manual flows are checklist items not yet executed in this session and the backend itself (torch + multi-GB model) is not covered by any automated test.
- REQ-img-4 — the missing-backend setup-guide and backend-failure propagation paths have manual flows but no automated test of their own.
