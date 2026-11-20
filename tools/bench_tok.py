#!/usr/bin/env python3
"""Token-speed benchmark for Ollama models.

Hits localhost:11434/api/generate, streams tokens, reports tokens/sec.
Usage:
    python3 bench_tok.py <model> [prompt]
"""
import sys, json, time, urllib.request

def bench(model, prompt):
    url = "http://localhost:11434/api/generate"
    payload = {"model": model, "prompt": prompt, "stream": True, "options": {"num_predict": 256, "temperature": 0.2}}
    req = urllib.request.Request(url, data=json.dumps(payload).encode(), headers={"Content-Type": "application/json"})
    t0 = time.time()
    n = 0
    with urllib.request.urlopen(req) as r:
        for line in r:
            line = line.strip()
            if not line: continue
            try:
                d = json.loads(line)
            except Exception:
                continue
            if d.get("done"):
                break
            tok = d.get("response", "")
            n += len(tok)
    dt = time.time() - t0
    print(f"{model}: {n} chars in {dt:.1f}s  ~{n/dt:.0f} chars/s  ({n/4:.0f} est tokens / {n/4/dt:.0f} est tok/s)")
    return n, dt

if __name__ == "__main__":
    model = sys.argv[1]
    prompt = sys.argv[2] if len(sys.argv) > 2 else "Write a Swift function that parses a JSON array of strings and returns the longest one. Include error handling and doc comments."
    bench(model, prompt)
