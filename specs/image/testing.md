---
spec: image.spec.md
---

# Image — testing

## Automated Testing

All in `Tests/TobKitTests/ImageModelsTests.swift`, run with `swift test` (also in CI,
`.github/workflows/ci.yml`). No test imports or executes `tools/image-gen.py` — the
diffusers backend itself is covered only by manual runs (it needs torch + a multi-GB
model).

| Test | Type | What It Covers |
|------|------|----------------|
| `ImageModelsTests.testImageModelTableCoversTheBackendRepos` | XCTest | The Swift table's names and repos match the seven `MODEL_MAP` pairs in `tools/image-gen.py`, in order (REQ-img-1, REQ-img-6). |
| `ImageModelsTests.testImageModelInstalledReadsTheHuggingFaceCache` | XCTest | `installed` detection against an injected cache root: a snapshot holding `model_index.json` → true; an empty root → false (REQ-img-3). |
| `ImageBackendTests.testResolvePythonPrefersTheImageVenv` | XCTest | `resolvePython`: the image venv wins when present; falls back to `/usr/bin/python3` when nothing matches (REQ-img-4). |
| `ImageModelsJSONTests.testImageModelsJSONEncodesASortedModelsEnvelope` | XCTest | `--json` payload: `{"models":[…]}` envelope, 7 entries, first = sd15 with repo/gated/installed, stable byte-identical re-encoding, `repo: null` for a repo-less model (REQ-img-2). |

## Manual Testing

- [ ] `tob image list-models`: seven models in table order; `installed` flags match
  `ls ~/.cache/huggingface/hub | grep models--`; gated column marks exactly
  flux-dev / qwen-image / qwen-image-2.1 (REQ-img-1, REQ-img-6).
- [ ] `tob image list-models --json`: parses as JSON; re-run and diff the output —
  byte-identical on the same machine state (REQ-img-2).
- [ ] `tob image generate "a red circle" --model <installed-model> --out /tmp/tob-img-test`
  with a model already in the HF cache: progress lines print, `[tob image] saved:
  /tmp/tob-img-test/<ts>-<slug>-<model>.png` names a real file, exit 0 (REQ-img-4,
  REQ-img-5).
- [ ] Determinism: the same prompt + `--seed` (pass the seed through by running
  `python3 tools/image-gen.py … --seed 42` directly, then via `tob image generate` which
  does not forward `--seed` today — see Open Questions) produces identical images when
  the seed is applied (REQ-img-5).
- [ ] Interpreter choice: with `~/venvs/image` present, the run uses it; with it absent,
  `PATH` python3 is used (REQ-img-4).
- [ ] Missing backend: temporarily point the workspace at a dir without the script (or
  test on a machine without `tools/image-gen.py`): `tob image generate x` prints the
  setup guide (model list, gating, pip hint, example) and exits 0 (REQ-img-4).
- [ ] Failure path: run the script directly with a bad model name (argparse choices) →
  non-zero exit; via `tob` with a backend that exits 1 → `image-gen.py exited with
  status 1 using <python>` and tob exits 1 (REQ-img-4; TOB-6).
- [ ] First-run download (un-gated model only, e.g. `sd15`): weights download from
  Hugging Face, then generation proceeds locally; no prompt data is sent anywhere
  (REQ-img-6; TOB-5 boundary).

## Edge Cases & Boundary Conditions

| Scenario | Expected Behavior |
|----------|-------------------|
| `--model` not in `MODEL_MAP` | argparse rejects the value with the choices list; non-zero exit propagates through `tob`. |
| Prompt starts/ends with non-alphanumerics (e.g. `-40 degree sunset`) | Slug strips edge dashes, so the file is `<ts>-40-degree-sunset-<model>.png` — no leading dash, no double-dash at the boundary. |
| Prompt with quotes or shell metacharacters | Passed as a single argv element through `Process` (no shell), so no injection; `tob image generate -- "-40 …"` style forwarding works. |
| `--out` directory missing or deeply nested | Created with intermediate directories. |
| No MPS (CPU-only run) | `device=cpu dtype=torch.float32`; slower but functional; qwen models pin their dtypes regardless (REQ-img-5). |
| HF-gated model without a logged-in token | `from_pretrained` raises (401/terms); script exits non-zero; `tob` reports the status and exits non-zero. |
| `~/venvs/image` exists but is broken (import fails) | The script's import error propagates; `tob` prints the exit status line and exits non-zero. |
| Two concurrent generations into the same out dir | Timestamp+slug filenames differ; no overwrite (same second + same prompt could collide — low risk, noted). |

## Open Questions

- `tob image generate` today forwards only the prompt, `--model`, and `--out` to the
  script; the backend's `--steps`, `--width`, `--height`, and `--seed` options are not
  reachable through the CLI (the Pi `/image` command likewise only passes `--model`/
  `--out`). Whether `tob image generate` should forward them is a design decision —
  noted so the contract doesn't promise what the code doesn't do.
