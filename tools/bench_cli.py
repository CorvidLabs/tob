#!/usr/bin/env python3
"""Benchmark oMLX models via the OpenAI-compatible API (handles thinking models).

Captures the final answer, and reports the server's tokens and tok/s over the
actual generation — never an estimate (REQ-omlx-11). This is the tool the
fledge bench lanes run.
Usage:
    python3 bench_cli.py [model ...] [--all] [--base-url URL] [--api-key-env NAME]
"""
import argparse, os, re, sys, time, urllib.request

from bench_tok import (
    DEFAULT_API_KEY_ENV, DEFAULT_BASE_URL, GenResult,
    build_payload, describe_error, empty_stream_error, make_request, report_line,
    resolve_api_key,
    resolve_models, server_error_message, stream_chunks,
)

ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]|\x1b\].*?\x07|\r")


def clean(s):
    s = ANSI.sub("", s)
    return s


def run(model, prompt, base_url=DEFAULT_BASE_URL, api_key=None):
    """One benchmark run. A failure comes back in `error`, never as answer text.

    The old code returned `"[ERROR: ...]"` as the answer, which reached the
    artifact files and was indistinguishable from model output to anything that
    read that directory later.
    """
    payload = build_payload(model, prompt)
    req = make_request(base_url, payload, api_key)
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            text, usage, timings, server_error = stream_chunks(r)
    except Exception as e:
        detail = describe_error(e)
        return GenResult("", time.time() - t0, None, {"t_first": None, "t_last": t0}, t0, detail)
    dt = time.time() - t0
    text = clean(text).strip()
    if server_error:
        return GenResult("", dt, usage, timings, t0, server_error_message(server_error))
    if not text:
        # A 200 stream whose deltas carry no content — a reasoning-only answer
        # or a server-side error chunk — is not a benchmark result.
        return GenResult("", dt, usage, timings, t0, empty_stream_error(usage))
    return GenResult(text, dt, usage, timings, t0, None)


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


def main():
    parser = argparse.ArgumentParser(
        description="Benchmark oMLX models via the OpenAI-compatible API")
    parser.add_argument("models", nargs="*", default=[])
    parser.add_argument("--all", action="store_true",
                        help="bench every model GET /v1/models reports")
    parser.add_argument("--base-url", default=DEFAULT_BASE_URL)
    parser.add_argument("--outdir", default="/tmp/tob_model_bench/cli",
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
            res = run(model, prompt, base_url=args.base_url, api_key=api_key)
            ext = "rs" if key == "rust" else "swift"
            fname = f"{outdir}/{model.replace(':', '_')}_{key}.{ext}"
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
        res = run(model, "Explain how Swift 6 strict concurrency actors work, with an example. Be thorough.",
                  base_url=args.base_url, api_key=api_key)
        if res.error:
            print(f"  speed: failed in {res.dt:.1f}s: {res.error}")
        else:
            print(report_line("  speed", res.text, res.dt, res.timings, res.usage, res.t0))
        if res.error or (res.usage or {}).get("completion_tokens") is None:
            failed = True
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
