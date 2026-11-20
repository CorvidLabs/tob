# Ollama coding evaluation — TOB / LocalTools

**Date:** 2026-11-20. **Machine:** Mac Studio M5 Ultra, 512 GB, macOS 27.2.

This file replaces an earlier pass that published the models' own ratings. Those ratings do not match the sources. `research/orchestra-recommendation.md` is the role assignment. Raw outputs are in `/tmp/tob_model_bench/`.

## What was run

- Herdr Pi, one model at a time, in `~/Development/_tob`: `qwen3.8-128k`, `flint-128k`, `nemotron-super-128k`, `nemotron-3.5-super`. Each wrote Swift, Rust, and a `tob context remember` snippet, then a summary.
- `qwen2.5-coder:32b` Herdr terminal `t8f` used model id `ollama/qwen2.5-coder:32b:off`. No files. Empty screen.
- One-shot code via `ollama run` for the models that did not get a Herdr file, saved under `/tmp/tob_model_bench/cli/`.
- `/api/chat` with a short `num_predict` stored empty files for thinking models. The answer was in `message.thinking` and `done_reason` was `length`. Those empty files are not scores.
- `glm4:9b` and `qwen2.5-coder:32b` were regenerated after a 400-token cutoff. The new files still fail `rustc`. Qwen 2.5 Swift passes `swiftc`. glm4 Swift does not.
- One cold Chough/SpecSync prompt for every model. Thinking was turned off for the models that otherwise returned empty content.

Every Swift file was compiled with `swiftc -swift-version 6`. Every Rust file was compiled with `rustc` 1.99.

## Scores

| Model | Mode | Swift | Rust | remember helper | Compiles |
|---|---|---|---|---|---|
| flint-128k | Herdr | 8 | 8 | 7 | Swift yes, Rust yes |
| nemotron-super-128k | Herdr | 8 | 8 | 7 | Swift yes, Rust yes (`toggle` id is `u32`) |
| nemotron-3.5-super | Herdr | 8 | 6 | 8 | Swift yes, Rust yes (types and methods private) |
| qwen3.8-128k | Herdr | 6 | 6 | 9 | Both yes. Swift uses `Int` and the methods are not `async`. |
| qwen3.8-128k | CLI | 8 | 8 | 8 | Swift yes, Rust yes |
| qwen3.8:27b | CLI only | 8 | 8 | 8 | Swift yes, Rust yes |
| flint:40b | CLI only | 7 | 7 | 6 | Swift yes, Rust yes |
| flint-128k | CLI | 4 | 8 | 6 | Swift no (`UUID` without Foundation). Rust yes |
| qwen2.5-coder:32b | CLI, Herdr blank | 8 | 4 | 5 | Swift yes. Rust no (missing `Clone`, private fields) |
| glm-4.7-flash | CLI only | 4 | 4 | 6 | Swift no (`let isDone`, `@main` has no `static func main`). Rust no (missing `Clone`, moved value) |
| glm4:9b | CLI, regenerated | 3 | 4 | 3 | Swift no (`async func`). Rust no (missing `Clone`) |

## Knowledge

The prompt listed the eight lifecycle points. Repeating them is not knowledge.

Qwen3.8, both tags, refused and did not invent a workflow.

With thinking off, Flint, both Nemotrons, glm-4.7-flash, glm4:9b, and qwen2.5-coder each produced a fluent paraphrase. All of them described `chough checkpoint` as a save point you can resume or roll back. qwen2.5 also said `chough session new` creates a git branch. The accurate Herdr write-ups from the Nemotron sessions were written inside this repo, which already contains the house rules.

## Speed

`eval_count / eval_duration` on the knowledge prompt:

| Model | tok/s |
|---|---|
| glm4:9b | ~92 |
| flint-128k, thinking off | ~76 |
| qwen3.8-128k and qwen3.8:27b | ~72 |
| nemotron-super-128k | ~66 |
| nemotron-3.5-super | ~55–65 |
| flint-128k, thinking on | ~50 |
| qwen2.5-coder:32b | ~32 |
| glm-4.7-flash | ~24–32 |

glm4 is the fastest and the worst Swift. The 79 GB models are quick once the runner is up. Slot count and resident memory are the constraint, not decode.
