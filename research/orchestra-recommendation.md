# TOB model orchestra

**Date:** 2026-11-20. **Machine:** Mac Studio M5 Ultra, 512 GB, macOS 27.2. **Ollama:** localhost:11434, 4 GPU slots.

Scores come from the files on disk. Each non-empty Swift file was compiled with `swiftc -swift-version 6`. Each Rust file was compiled with `rustc` 1.99. The models' own 1–10 ratings are not the scores below.

Evidence lives in `/tmp/tob_model_bench/`. Herdr Pi sessions that wrote code: `qwen3.8-128k`, `flint-128k`, `nemotron-super-128k`, `nemotron-3.5-super`. The Qwen 2.5 Herdr terminal (`t8f`) was launched as `ollama/qwen2.5-coder:32b:off`, wrote no files, and the screen is empty.

`flint-128k` and `flint:40b` are one Flint family (int4, 22 GB). `qwen3.8-128k` and `qwen3.8:27b` are one Qwen3.5 family (nvfp4, 18 GB). The `128k` tag is the one that pins `num_ctx` to 131072. They are not extra seats.

## 1. Results

Where a Herdr file exists, that file is the score. Other rows are one-shot CLI.

| Model | Size | Swift | Rust | Chough/TOB code | Overall | Eval tok/s | SpecSync/Chough knowledge |
|---|---|---|---|---|---|---|---|
| flint-128k | 22 GB | 8 | 8 | 7 | 7.7 | ~50 thinking, ~76 thinking off | Paraphrase. Checkpoint described as a rollback save. Empty when thinking used the budget. |
| nemotron-super-128k | 79 GB | 8 | 8 | 7 | 7.7 | ~66 | Paraphrase. Checkpoint described as pause and resume. Empty until thinking was turned off. |
| nemotron-3.5-super | 79 GB | 8 | 6 | 8 | 7.3 | ~55–65 | Same paraphrase. Empty until thinking was turned off. |
| qwen3.8-128k | 18 GB | 6 | 6 | 9 | 7.0 | ~72 | Refused. Said it does not know Chough or SpecSync and would not invent the lifecycle. |
| qwen3.8:27b | 18 GB | 8 CLI | 8 CLI | 8 CLI | 8.0 CLI | ~72 | Same refusal. Same family as `qwen3.8-128k`. |
| flint:40b | 22 GB | 7 CLI | 7 CLI | 6 CLI | 6.7 CLI | ~50 | Same family as `flint-128k`. Empty while thinking. |
| qwen2.5-coder:32b | 19 GB | 8 CLI | 4 | 5 | 5.7 CLI | ~32 | Paraphrase, plus a false claim that `session new` creates a git branch. Herdr produced nothing. |
| glm-4.7-flash | 19 GB | 4 | 4 | 6 | 4.7 CLI | ~24–32 | Paraphrase. Checkpoint wrong. Empty when thinking used the budget. |
| glm4:9b | 5.5 GB | 3 | 4 | 3 | 3.3 | ~92 | Paraphrase. Checkpoint wrong. |

Overall is the mean of the three coding scores. Token speed is `eval_count / eval_duration` on one shared knowledge prompt. Thinking tokens count. An earlier chars/s passage is not this number.

After `ollama stop`, the next Nemotron request reported `load_duration` of about 8s and 13s. The weights were still in the file cache. That is not a cold read of 79 GB from a flushed disk.

## 2. Per model

### flint-128k

Herdr Swift is a `Sendable` `TodoItem` with `UUID`, an actor, `async` `add` / `toggle` / `allTodos`, doc comments, and `@main`. `swiftc` exited 0 and the demo toggled one of three items. Herdr Rust is a public `Mutex<Vec<TodoItem>>` with `u64`, `Clone`, rustdoc, and `main`. `rustc` exited 0. The remember helper is a real ArgumentParser subcommand that appends to `.tob/context/<domain>.md`. It is thinner than Qwen's helper.

The one-shot Swift file does not compile: it uses `UUID` and never imports Foundation. `flint:40b`'s one-shot Swift did compile. That is one-sample variance inside one family.

With thinking left on, a 1600-token budget produced an empty answer. With thinking off, Flint wrote a full eight-point paraphrase at about 76 tok/s and called `chough checkpoint` a snapshot you can roll back to.

### nemotron-super-128k

Herdr Swift matches the spec, compiles, and runs. Herdr Rust matches, compiles, and runs. `toggle` takes `u32` rather than `u64`. The remember helper follows the repo's `Remember` shape. The agent's own write-up scored this 9/10. The files are an 8.

The Herdr lifecycle text is accurate, including "native status decides, not the checkpoint's suggestion." Those sentences are already in this repo. On a cold prompt, with thinking off, the model called checkpoint a pause-and-resume save. With thinking on, the content field was empty or cut off mid-sentence.

### nemotron-3.5-super

Herdr Swift matches the spec, compiles, and runs. Herdr Rust compiles and runs. `TodoItem`, `TodoStore`, and the methods are private. The store is a `HashMap` behind two mutexes. The comments are block comments, not rustdoc. The remember helper is close to the real command. Cold answer was empty until thinking was turned off, then it was the same save-point paraphrase.

### qwen3.8-128k

Herdr Swift compiles and runs. The comment says the methods are async. The methods are not async, and `id` is `Int`. Herdr Rust compiles. `add` returns `u32` instead of `TodoItem`, and the types are private. The agent reported that the first `rustc` failed on a missing `Clone` and that it added the derive. The file on disk has the derive and compiles. The broken intermediate was not kept. Herdr Chough is the closest of the set to `Sources/tob/main.swift`: `AsyncParsableCommand`, a `###` timestamp, directory creation, trailing-newline normalize.

One-shot Swift and Rust, for both Qwen tags, followed the spec and compiled. The agent sample is the one that drifted. `qwen3.8:27b` had no Herdr session. Its one-shot public Rust API returns `TodoItem` and `bool`, and the remember helper rejects unsafe domain names.

Both tags, asked cold, said they do not know Chough, SpecSync, or CorvidLabs, and they declined to invent the lifecycle.

### flint:40b

CLI only. Same family as `flint-128k`. One-shot Swift and Rust compiled and ran.

### qwen2.5-coder:32b

Herdr produced no code. The launch id was `ollama/qwen2.5-coder:32b:off`. This model has no thinking switch. Regenerated one-shot Swift compiles and runs: UUID, async actor, three items, the second toggled. Rust does not compile: `TodoItem` is not `Clone`, and `main` reads private fields. The command it wrote is `tob <text> --domain`, not `tob context remember`. About 32 tok/s. The model card context is 32768. The cold answer says `chough session new` creates a git branch, and that checkpoint is a pause/resume save.

### glm-4.7-flash

CLI only. Thinking model, 198K context on the card, about 24–32 tok/s. Swift does not compile: `isDone` is `let`, and `@main` has an instance `run()` instead of `static func main`. Rust does not compile: missing `Clone`, and `add` returns a moved value. With thinking on, the knowledge answer was empty. With thinking off, it paraphrased the eight points and called checkpoint a resume point. It also described build as compiling and done as merged.

### glm4:9b

About 92 tok/s. Swift does not compile: it writes `async func`, which is illegal, and `isDone` is `let` while `toggle` mutates it. Rust does not compile: it clones the `Vec` without `Clone`. The remember command is `struct TobCLI: Command`, which is not ArgumentParser, and `write` replaces the file. The first 400-token run was truncated. The regenerated files have the same Swift and Rust defects, so the failure is the model.

## 3. Roles

| Role | Model | Why |
|---|---|---|
| Default, everyday `tob` chat | `qwen3.8-128k` | Fastest model whose one-shot Swift and Rust compiled (~72 tok/s, 18 GB). Asked about Chough, it said it does not know and stopped. |
| Primary worker | `flint-128k` | The Pi session followed the Swift and Rust spec and both files compiled. About 76 tok/s with thinking off. Prior Chough bake-off: the code was right and the paperwork was skipped. |
| Secondary, correctness-first | `nemotron-super-128k` | The other Pi session that followed the spec and compiled. A different family, so it is a real second implementation. About 66 tok/s once loaded. |
| Complex-task worker | `nemotron-super-128k` | Same model. Nothing else earned a long architectural turn. One seat, two jobs. Do not load `nemotron-3.5-super` beside it. |
| Primary reviewer | `nemotron-super-128k` | This bench did not review a diff. The seat stays from the Chough bake-off. A short prompt with thinking on can return an empty review. An empty review is a failed review. |
| Deep reviewer | `flint-128k` | This bench did not review a diff. The seat stays from the bake-off. Flint does not review Flint's code. |
| Fast second check | `qwen3.8-128k` | Fast. The Pi sample compiled after dropping `UUID` and `async`, and the comment described the methods as async. It stays a second check. |
| Council | `nemotron-super-128k` (chair), `flint-128k`, `qwen3.8-128k` | Put the house rules in the prompt. Qwen will say when it does not know them. Flint and Nemotron will draft a plausible lifecycle, and with thinking on they may emit nothing. |

Not seated:

- `glm4:9b`. Fastest decode, illegal Swift.
- `glm-4.7-flash`. Slow, neither language compiled. The 198K window was not tested as a reader.
- `qwen2.5-coder:32b`. 32k context, Rust does not compile, Herdr launch was blank, invents Chough details.
- `flint:40b` and `qwen3.8:27b`. Same families as the `128k` tags.
- `nemotron-3.5-super`. Rust API was private. Loading it next to super spends a second slot and about 80 GB.

## 4. GPU slots

Four slots. Both 79 GB models are two slots and about 170 GB. Leave them unloaded for ordinary work. Keep `qwen3.8-128k` and `flint-128k` warm. Load `nemotron-super-128k` for a complex turn or a review, then let it expire.

## 5. Next steps

1. Point everyday `tob` chat at `qwen3.8-128k`. Point `flint-worker` at code. Point `nemotron-reviewer` at diffs Flint did not write.
2. Stop launching Qwen 2.5 as `ollama/qwen2.5-coder:32b:off`.
3. Put the Chough rules in the worker prompt. No local model recalled them. The failure mode that matters: Flint, both Nemotrons, both GLMs, and Qwen 2.5 described `chough checkpoint` as a save point you can resume or roll back. Native status decides the gate.
4. When a thinking model returns empty content and `done_reason=length`, raise the budget or turn thinking off. Do not score the empty file.
