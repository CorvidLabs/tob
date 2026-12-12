#!/usr/bin/env python3
"""Token-speed benchmark for oMLX models.

Hits the oMLX OpenAI-compatible API (default http://127.0.0.1:8000/v1),
streams the chat completion, reports tokens/sec from the usage fields.
Usage:
    python3 bench_tok.py <model> [prompt] [--base-url URL] [--api-key-env NAME]
"""
import argparse, json, os, sys, time, urllib.request

DEFAULT_BASE_URL = "http://127.0.0.1:8000/v1"
DEFAULT_API_KEY_ENV = "OMLX_API_KEY"


def resolve_api_key(env_name):
    """Return the API key from the env var named by env_name, or None."""
    return os.environ.get(env_name) or None


def build_payload(model, prompt, num_predict=256, temperature=0.2):
    return {
        "model": model,
        "messages": [{"role": "user", "content": prompt}],
        "stream": True,
        "stream_options": {"include_usage": True},
        "max_tokens": num_predict,
        "temperature": temperature,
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


def bench(model, prompt, base_url=DEFAULT_BASE_URL, api_key=None, num_predict=256):
    payload = build_payload(model, prompt, num_predict=num_predict)
    req = make_request(base_url, payload, api_key)
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            text, usage = stream_chunks(r)
    except Exception as e:
        dt = time.time() - t0
        print(f"{model}: failed in {dt:.1f}s: {e}")
        return None, dt
    dt = time.time() - t0
    n = len(text)
    tokens = (usage or {}).get("completion_tokens")
    if tokens is not None:
        print(f"{model}: {n} chars in {dt:.1f}s  ~{n/max(dt,0.01):.0f} chars/s  "
              f"({tokens} tokens / {tokens/max(dt,0.01):.0f} tok/s)")
    else:
        print(f"{model}: {n} chars in {dt:.1f}s  ~{n/max(dt,0.01):.0f} chars/s  "
              f"({n/4:.0f} est tokens / {n/4/max(dt,0.01):.0f} est tok/s)")
    return n, dt


def main():
    parser = argparse.ArgumentParser(
        description="Token-speed benchmark for oMLX models")
    parser.add_argument("model")
    parser.add_argument("prompt", nargs="?",
                        default="Write a Swift function that parses a JSON array of strings and returns the longest one. Include error handling and doc comments.")
    parser.add_argument("--base-url", default=DEFAULT_BASE_URL)
    parser.add_argument("--api-key-env", default=DEFAULT_API_KEY_ENV)
    args = parser.parse_args()
    api_key = resolve_api_key(args.api_key_env)
    n, dt = bench(args.model, args.prompt, base_url=args.base_url, api_key=api_key)
    sys.exit(0 if n is not None else 1)


if __name__ == "__main__":
    main()
