#!/usr/bin/env python3
"""Benchmark oMLX models: token speed + coding output for Swift/Rust/Chough tasks.

Uses the oMLX OpenAI-compatible API (default http://127.0.0.1:8000/v1). The
token numbers are the server's usage fields over the actual generation, never
an estimate (REQ-omlx-11).
Usage:
    python3 tools/bench_models.py [model ...] [--all] [--base-url URL] [--api-key-env NAME]
"""
import argparse, os, sys, time, urllib.request

from bench_tok import (
    DEFAULT_API_KEY_ENV, DEFAULT_BASE_URL, FALLBACK_MODELS, GenResult,
    build_payload, describe_error, empty_stream_error, make_request, report_line,
    resolve_api_key,
    token_label,
    resolve_models, stream_chunks,
)

DEFAULT_MODELS = FALLBACK_MODELS

CODE_TASKS = {
    "swift": ("Swift", """
Write a Swift 6 strict-concurrency struct `TodoStore` that:
- Holds an array of `TodoItem` (id: UUID, title: String, isDone: Bool) as an actor-isolated state
- Provides async `add(_ title: String) -> TodoItem`, `toggle(id: UUID)`, and `allTodos() -> [TodoItem]`
- Uses `/** ... */` doc comments (3+ lines) and `///` for 1-2 line comments
- Includes a `main` demo that adds 3 items, toggles one, and prints the result
Return ONLY the Swift code, no markdown fences.
"""),
    "rust": ("Rust", """
Write a Rust crate with a struct `TodoStore` that:
- Holds a Vec<TodoItem> (id: u64, title: String, done: bool) behind a Mutex/RwLock
- Provides fn add(title: &str) -> TodoItem, fn toggle(id: u64) -> bool, fn all() -> Vec<TodoItem>
- Includes doc comments on every public item
- Includes a main() demo adding 3 items, toggling one, printing results
Return ONLY the Rust code, no markdown fences.
"""),
    "chough": ("Chough/TOB", """
You are working in Tob's `tob` CLI toolkit (Swift package `Tob` at ~/Development/_tob).
The `tob context` command manages per-domain Markdown memory files under _tob/.tob/context/.
Write the Swift code for a new `tob context remember <text> --domain <name>` subcommand using swift-argument-parser,
plus the TobKit helper that appends a timestamped entry to _tob/.tob/context/<domain>.md.
Return ONLY the Swift code, no markdown fences.
"""),
}


def generate(model, prompt, base_url=DEFAULT_BASE_URL, api_key=None, num_predict=400):
    """One generation. Failures come back in `error`, never as answer text."""
    payload = build_payload(model, prompt, num_predict=num_predict)
    req = make_request(base_url, payload, api_key)
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            text, usage, timings = stream_chunks(r)
    except Exception as e:
        detail = describe_error(e)
        print(f"  failed in {time.time() - t0:.1f}s: {detail}")
        return GenResult("", time.time() - t0, None, {"t_first": None, "t_last": t0}, t0, detail)
    dt = time.time() - t0
    error = None if text else empty_stream_error(usage)
    return GenResult(text, dt, usage, timings, t0, error)


def main():
    parser = argparse.ArgumentParser(
        description="Benchmark oMLX models: token speed + coding output")
    parser.add_argument("models", nargs="*", default=list(DEFAULT_MODELS))
    parser.add_argument("--all", action="store_true",
                        help="bench every model GET /v1/models reports")
    parser.add_argument("--base-url", default=DEFAULT_BASE_URL)
    parser.add_argument("--outdir", default="/tmp/tob_model_bench",
                        help="where the answer files are written")
    parser.add_argument("--api-key-env", default=DEFAULT_API_KEY_ENV)
    args = parser.parse_args()
    api_key = resolve_api_key(args.api_key_env)
    models = resolve_models(args.models, args.all, base_url=args.base_url, api_key=api_key)
    outdir = args.outdir
    os.makedirs(outdir, exist_ok=True)
    failed = False
    for model in models:
        print(f"\n===== {model} =====")
        for key, (label, prompt) in CODE_TASKS.items():
            res = generate(model, prompt, base_url=args.base_url, api_key=api_key)
            nchars = len(res.text)
            ext = "rs" if key == "rust" else "swift"
            fname = f"{outdir}/{model.replace(':', '_')}_{key}.{ext}"
            # An artifact file holds model output or nothing. A failure is
            # printed and counted, never written where a later reader would
            # take it for an answer.
            if res.text:
                with open(fname, "w") as f:
                    f.write(res.text)
                where = f" -> {fname}"
            else:
                where = " -> no artifact written"
            if res.error:
                print(f"  {label}: failed in {res.dt:.1f}s: {res.error}{where}")
            else:
                print(report_line(f"  {label}", res.text, res.dt, res.timings, res.usage, res.t0) + where)
            if res.error or (res.usage or {}).get("completion_tokens") is None:
                failed = True
        res = generate(model,
                       "Explain how Swift 6 strict concurrency actors work, with an example. Be thorough.",
                       base_url=args.base_url, api_key=api_key, num_predict=300)
        if res.error:
            print(f"  speed: failed in {res.dt:.1f}s: {res.error}")
        else:
            print(report_line("  speed", res.text, res.dt, res.timings, res.usage, res.t0))
        if res.error or (res.usage or {}).get("completion_tokens") is None:
            failed = True
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
