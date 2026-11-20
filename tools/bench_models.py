#!/usr/bin/env python3
"""Benchmark Ollama models: token speed + coding output for Swift/Rust/Chough tasks."""
import sys, json, time, urllib.request, os

URL = "http://localhost:11434/api/generate"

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

THINKING = {"glm-4.7-flash", "qwen3.8-128k", "qwen3.8:27b"}

def generate(model, prompt, num_predict=400):
    if model in THINKING:
        num_predict = max(num_predict, 900)
    payload = {"model": model, "messages": [{"role": "user", "content": prompt}],
               "stream": True, "options": {"num_predict": num_predict, "temperature": 0.2}}
    req = urllib.request.Request("http://localhost:11434/api/chat",
                                 data=json.dumps(payload).encode(), headers={"Content-Type": "application/json"})
    t0 = time.time()
    chunks = []
    try:
        with urllib.request.urlopen(req) as r:
            for line in r:
                line = line.strip()
                if not line: continue
                try: d = json.loads(line)
                except Exception: continue
                chunks.append(d.get("message", {}).get("content", ""))
                if d.get("done"): break
    except Exception:
        payload = {"model": model, "prompt": prompt, "stream": True,
                   "options": {"num_predict": num_predict, "temperature": 0.2}}
        req = urllib.request.Request(URL, data=json.dumps(payload).encode(), headers={"Content-Type": "application/json"})
        t0 = time.time()
        chunks = []
        with urllib.request.urlopen(req) as r:
            for line in r:
                line = line.strip()
                if not line: continue
                try: d = json.loads(line)
                except Exception: continue
                chunks.append(d.get("response", ""))
                if d.get("done"): break
    dt = time.time() - t0
    text = "".join(chunks)
    return text, dt

if __name__ == "__main__":
    models = sys.argv[1:] or ["glm4:9b"]
    outdir = "/tmp/tob_model_bench"
    os.makedirs(outdir, exist_ok=True)
    for model in models:
        print(f"\n===== {model} =====")
        for key,(label,prompt) in CODE_TASKS.items():
            text, dt = generate(model, prompt)
            ext = "rs" if key=="rust" else "swift"
            fname = f"{outdir}/{model.replace(':','_')}_{key}.{ext}"
            with open(fname,"w") as f: f.write(text)
            nchars=len(text)
            print(f"  {label}: {nchars} chars in {dt:.1f}s (~{nchars/max(dt,0.01):.0f} chars/s) -> {fname}")
        # token speed
        text, dt = generate(model, "Explain how Swift 6 strict concurrency actors work, with an example. Be thorough.", num_predict=300)
        print(f"  speed: {len(text)} chars in {dt:.1f}s (~{len(text)/max(dt,0.01):.0f} chars/s)")
