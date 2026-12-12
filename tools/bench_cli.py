#!/usr/bin/env python3
"""Benchmark oMLX models via the OpenAI-compatible API (handles thinking models).

Captures the final answer (after thinking), measures wall time + chars/s.
Usage:
    python3 bench_cli.py <model> [model ...] [--base-url URL] [--api-key-env NAME]
"""
import argparse, json, os, re, sys, time, urllib.request

DEFAULT_BASE_URL = "http://127.0.0.1:8000/v1"
DEFAULT_API_KEY_ENV = "OMLX_API_KEY"

ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]|\x1b\].*?\x07|\r")


def clean(s):
    s = ANSI.sub("", s)
    return s


def resolve_api_key(env_name):
    """Return the API key from the env var named by env_name, or None."""
    return os.environ.get(env_name) or None


def build_payload(model, prompt):
    return {
        "model": model,
        "messages": [{"role": "user", "content": prompt}],
        "stream": True,
        "stream_options": {"include_usage": True},
        "temperature": 0.2,
    }


def make_request(base_url, payload, api_key):
    req = urllib.request.Request(
        base_url.rstrip("/") + "/chat/completions",
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
    )
    if api_key:
        req.add_header("Authorization", "Bearer " + api_key)
    return req


def stream_chunks(response):
    """Collect (content, usage) from an SSE stream response.

    Content comes from choices[0].delta.content; reasoning_content is a
    separate field and is never captured as answer text. Usage is the last
    usage field in the stream (normally the final chunk before [DONE]).
    """
    chunks = []
    usage = None
    for line in response:
        if isinstance(line, bytes):
            line = line.decode("utf-8", errors="replace")
        line = line.strip()
        if not line:
            continue
        if line.startswith("data:"):
            line = line[len("data:"):].strip()
        if not line or line == "[DONE]":
            continue
        try:
            d = json.loads(line)
        except Exception:
            continue
        if d.get("usage"):
            usage = d["usage"]
        choices = d.get("choices") or []
        if choices:
            content = choices[0].get("delta", {}).get("content", "")
            if content:
                chunks.append(content)
    return "".join(chunks), usage


def run(model, prompt, base_url=DEFAULT_BASE_URL, api_key=None):
    payload = build_payload(model, prompt)
    req = make_request(base_url, payload, api_key)
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            text, _usage = stream_chunks(r)
    except Exception as e:
        dt = time.time() - t0
        return f"[ERROR: {e}]", dt
    dt = time.time() - t0
    text = clean(text)
    # For thinking models, take everything after the last "done thinking." marker
    marker = "...done thinking."
    idx = text.rfind(marker)
    if idx != -1:
        text = text[idx + len(marker):]
    # Also drop any leading "Thinking..." blocks that leaked
    text = text.strip()
    return text, dt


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
    parser.add_argument("models", nargs="*", default=["Qwen4-35B-A3B-oQ6e-mtp"])
    parser.add_argument("--base-url", default=DEFAULT_BASE_URL)
    parser.add_argument("--api-key-env", default=DEFAULT_API_KEY_ENV)
    args = parser.parse_args()
    api_key = resolve_api_key(args.api_key_env)
    outdir = "/tmp/tob_model_bench/cli"
    os.makedirs(outdir, exist_ok=True)
    failed = False
    for model in args.models:
        print(f"\n===== {model} =====")
        results = {}
        for key, (label, prompt) in CODE_TASKS.items():
            text, dt = run(model, prompt, base_url=args.base_url, api_key=api_key)
            ext = "rs" if key == "rust" else "swift"
            fname = f"{outdir}/{model.replace(':', '_')}_{key}.{ext}"
            with open(fname, "w") as f:
                f.write(text)
            results[key] = (len(text), dt)
            print(f"  {label}: {len(text)} chars in {dt:.1f}s (~{len(text)/max(dt,0.01):.0f} chars/s) -> {fname}")
            if text.startswith("[ERROR"):
                failed = True
        text, dt = run(model, "Explain how Swift 6 strict concurrency actors work, with an example. Be thorough.",
                       base_url=args.base_url, api_key=api_key)
        print(f"  speed: {len(text)} chars in {dt:.1f}s (~{len(text)/max(dt,0.01):.0f} chars/s)")
        if text.startswith("[ERROR"):
            failed = True
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
