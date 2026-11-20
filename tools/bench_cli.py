#!/usr/bin/env python3
"""Benchmark Ollama models via `ollama run` CLI (handles thinking models).

Captures the final answer (after thinking), measures wall time + chars/s.
Usage:
    python3 bench_cli.py <model> [model ...]
"""
import sys, subprocess, time, re, os

ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]|\x1b\].*?\x07|\r")

def clean(s):
    s = ANSI.sub("", s)
    return s

def run(model, prompt):
    t0 = time.time()
    try:
        out = subprocess.run(
            ["ollama", "run", model],
            input=prompt, text=True, capture_output=True, timeout=600,
        )
    except subprocess.TimeoutExpired:
        return f"[TIMEOUT]", 600
    dt = time.time() - t0
    text = clean(out.stdout)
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
You are working in Tob's `tob` CLI toolkit (Swift package `LocalTools` at ~/Development/_tob).
The `tob context` command manages per-domain Markdown memory files under _tob/.tob/context/.
Write the Swift code for a new `tob context remember <text> --domain <name>` subcommand using swift-argument-parser,
plus the TobKit helper that appends a timestamped entry to _tob/.tob/context/<domain>.md.
Return ONLY the Swift code, no markdown fences.
"""),
}

if __name__ == "__main__":
    models = sys.argv[1:] or ["glm4:9b"]
    outdir = "/tmp/tob_model_bench/cli"
    os.makedirs(outdir, exist_ok=True)
    for model in models:
        print(f"\n===== {model} =====")
        results = {}
        for key,(label,prompt) in CODE_TASKS.items():
            text, dt = run(model, prompt)
            ext = "rs" if key=="rust" else "swift"
            fname = f"{outdir}/{model.replace(':','_')}_{key}.{ext}"
            with open(fname,"w") as f: f.write(text)
            results[key] = (len(text), dt)
            print(f"  {label}: {len(text)} chars in {dt:.1f}s (~{len(text)/max(dt,0.01):.0f} chars/s) -> {fname}")
        text, dt = run(model, "Explain how Swift 6 strict concurrency actors work, with an example. Be thorough.")
        print(f"  speed: {len(text)} chars in {dt:.1f}s (~{len(text)/max(dt,0.01):.0f} chars/s)")
