#!/usr/bin/env python3
"""Token-speed benchmark for oMLX models.

Hits the oMLX OpenAI-compatible API (default http://127.0.0.1:8000/v1),
streams the chat completion, and reports tok/s over the actual generation —
the server's own usage fields, never an estimate (REQ-omlx-11).
Usage:
    python3 bench_tok.py <model> [prompt] [--base-url URL] [--api-key-env NAME]
"""
import argparse, collections, json, os, socket, sys, time, urllib.error, urllib.request

DEFAULT_BASE_URL = "http://127.0.0.1:8000/v1"
DEFAULT_API_KEY_ENV = "OMLX_API_KEY"
#: The names the tools fall back to when the server cannot answer
#: `GET /v1/models`. A fallback, never the first choice (REQ-omlx-11).
FALLBACK_MODELS = ["Qwen4-35B-A3B-oQ6e-mtp"]
#: Printed when the server reported no usage. A benchmark line whose only job
#: is a number must not invent one, so this is loud, not a `chars/4` guess.
NO_USAGE = "usage: not reported by server"

#: One generation: the answer, the wall time, the server's usage, the stream
#: timings and the moment the request went out, plus the failure when there is
#: one. `error` is never written into an artifact file.
GenResult = collections.namedtuple("GenResult", "text dt usage timings t0 error")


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


def describe_error(e):
    """Say what actually failed.

    A 401, a timeout and a refused connection are three different failures and
    used to print as one flattened string. An HTTPError carries the server's
    own body (oMLX answers an unknown model with a 404 and a reason), so that
    body is read here rather than dropped.
    """
    if isinstance(e, urllib.error.HTTPError):
        body = ""
        try:
            body = e.read().decode("utf-8", errors="replace").strip()
        except Exception:
            body = ""
        detail = f"HTTP {e.code} {e.reason}"
        return f"{detail}: {body}" if body else detail
    if isinstance(e, socket.timeout):
        return f"timed out after the request's deadline: {e}"
    if isinstance(e, urllib.error.URLError):
        return f"could not reach the server: {e.reason}"
    return f"{type(e).__name__}: {e}"


def list_models(base_url=DEFAULT_BASE_URL, api_key=None):
    """The model ids the server reports at `GET /v1/models` (REQ-omlx-11).

    The tools ask the server what it holds; the hardcoded names are only what
    they run when the server cannot answer.
    """
    req = urllib.request.Request(
        base_url.rstrip("/") + "/models", headers={"Content-Type": "application/json"})
    if api_key:
        req.add_header("Authorization", "Bearer " + api_key)
    with urllib.request.urlopen(req, timeout=30) as r:
        body = json.loads(r.read().decode("utf-8", errors="replace"))
    ids = []
    for entry in body.get("data") or []:
        if isinstance(entry, str) and entry:
            ids.append(entry)
        elif isinstance(entry, dict) and entry.get("id"):
            ids.append(entry["id"])
    return ids


def resolve_models(requested, all_models, base_url=DEFAULT_BASE_URL, api_key=None):
    """The models to bench, resolved against `GET /v1/models`.

    `--all` takes the server's list; a requested name that the server does not
    report is warned about and still attempted, because the alternative is a
    silent guess. When the server cannot answer at all, the hardcoded list is
    used and the fallback is printed rather than passed off as live.
    """
    try:
        live = list_models(base_url, api_key)
    except Exception as e:
        print(f"GET /v1/models failed ({describe_error(e)}); "
              f"falling back to the hardcoded list {', '.join(FALLBACK_MODELS)}")
        return list(requested) or list(FALLBACK_MODELS)
    if not live:
        print("GET /v1/models reported no models; falling back to the hardcoded list")
        return list(requested) or list(FALLBACK_MODELS)
    if all_models:
        return live
    for name in requested:
        if name not in live:
            print(f"warning: {name} is not in GET /v1/models (server holds: {', '.join(live)})")
    return live if not requested else list(requested)


def stream_chunks(response):
    """Collect (content, usage, timings) from an SSE stream.

    Content comes from choices[0].delta.content; reasoning_content is a
    separate field and is never captured as answer text. Usage is the last
    usage field in the stream (normally the final chunk before [DONE]).

    The timings are what tok/s is measured over: `t_first` is the first content
    delta and `t_last` the end of the stream. Dividing by the whole request
    would count the connect and the prefill as generation.
    """
    chunks = []
    usage = None
    t_first = None
    error = None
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
                if t_first is None:
                    t_first = time.time()
                chunks.append(content)
        elif d.get("error"):
            # A server error chunk carries no choices; capture it so the caller
            # surfaces it loudly rather than reading it as an empty answer.
            error = d["error"]
    return "".join(chunks), usage, {"t_first": t_first, "t_last": time.time()}, error


def server_error_message(error):
    """The message a server error chunk carries, for loud printing."""
    if isinstance(error, dict):
        return error.get("message") or json.dumps(error)
    return str(error)


def generation_seconds(timings, dt):
    """Seconds of generation as the client can see them: t_last - t_first.

    A single-chunk answer has no interval to measure, and an empty stream has
    none either, so the whole request is the honest fallback there. This is the
    client's last resort, not its first choice — see generation_metrics.
    """
    first = (timings or {}).get("t_first")
    last = (timings or {}).get("t_last")
    if first is None or last is None or last - first <= 0:
        return dt
    return last - first


def generation_metrics(usage, timings=None, dt=None):
    """Tokens per second, and where that number came from.

    The server's own measurement wins. oMLX measures the generation and reports
    it in the usage block — generation_tokens_per_second, generation_duration,
    time_to_first_token, prompt_tokens_per_second — and measured against the
    live server on 2026-12-12 that is the only honest number available: oMLX
    delivers a short completion in one to five SSE chunks, so a client interval
    measures the network flush rather than the model. GLM's 75-token reply
    arrived across a 0.001s interval on the client's clock — 4100 tok/s —
    against the server's own 1.03s and 72.67 tok/s.

    Client timings are the fallback for a server that reports none of it, and
    the line then says "measured", so a reader never mistakes it for a server
    number.
    """
    usage = usage or {}
    timings = timings or {}
    tokens = usage.get("completion_tokens")
    server_tps = usage.get("generation_tokens_per_second")
    server_gen = usage.get("generation_duration")
    if isinstance(server_tps, (int, float)):
        tps, source = float(server_tps), "server"
    elif tokens is not None and server_gen:
        tps, source = tokens / server_gen, "server"
    else:
        tps = tokens / generation_seconds(timings, dt) if tokens is not None else None
        source = "measured"
    generation = server_gen if server_gen else generation_seconds(timings, dt)
    return {
        "tps": tps,
        "source": source,
        "generation": generation,
        "generation_source": "server" if server_gen else "measured",
        "ttft": usage.get("time_to_first_token"),
        "prefill_tps": usage.get("prompt_tokens_per_second"),
    }


def token_label(usage, metrics):
    """The server's token count and tok/s, or the loud absence of them.

    Never an estimate: REQ-omlx-11 takes the count from `usage`. A server that
    reports no usage is told so in words, on the line a reader would otherwise
    read as a measurement.
    """
    tokens = (usage or {}).get("completion_tokens")
    if tokens is None:
        return NO_USAGE
    tps = (metrics or {}).get("tps")
    if tps is None:
        return f"({tokens} tokens, no generation time reported)"
    return f"({tokens} tokens / {tps:.1f} tok/s {(metrics or {}).get('source')})"


def empty_stream_error(usage):
    """Why a 200 stream carried no answer, when the server can say.

    Measured live 2026-12-12: on the coding tasks Qwen4 spent all 400 allowed
    tokens on reasoning and never emitted a content delta. "No content" alone
    reads like a broken tool; the usage block says what actually happened.
    """
    details = (usage or {}).get("completion_tokens_details") or {}
    reasoning = details.get("reasoning_tokens")
    tokens = (usage or {}).get("completion_tokens")
    if reasoning:
        return (f"the stream carried no content: {reasoning} of {tokens} completion "
                f"tokens were reasoning, so the token cap was spent before any answer")
    return "the stream carried no content"


def report_line(prefix, text, dt, timings, usage, t0):
    """One benchmark line: chars, tokens, tok/s and its source, prompt, TTFT.

    A number from the client's clock is never printed unlabelled beside a
    server-labelled rate: the request's wall time says "wall", and a generation
    interval the client measured says "measured". Mixing the two clocks on one
    line is how a 0.001s flush came to read as 4100 tok/s.
    """
    m = generation_metrics(usage, timings, dt)
    n = len(text or "")
    wall = " wall" if m.get("source") == "server" else ""
    parts = [f"{prefix}: {n} chars in {dt:.1f}s{wall}", f"~{n/max(dt,0.01):.0f} chars/s",
             token_label(usage, m)]
    extra = []
    prompt = (usage or {}).get("prompt_tokens")
    if prompt is not None:
        prefill = f" / {m['prefill_tps']:.1f} tok/s prefill" if m.get("prefill_tps") else ""
        extra.append(f"prompt {prompt} tok{prefill}")
    ttft = m.get("ttft")
    if ttft is not None:
        extra.append(f"ttft {ttft:.2f}s")
    elif (timings or {}).get("t_first") is not None:
        extra.append(f"ttft {max(timings['t_first'] - t0, 0.0):.2f}s measured")
    if extra:
        parts.append("  " + "  ".join(extra))
    if m.get("generation"):
        label = "" if m.get("generation_source") == "server" else " measured"
        parts.append(f"generation {m['generation']:.2f}s{label}")
    return "  ".join(parts)


def bench(model, prompt, base_url=DEFAULT_BASE_URL, api_key=None, num_predict=256):
    payload = build_payload(model, prompt, num_predict=num_predict)
    req = make_request(base_url, payload, api_key)
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            text, usage, timings, server_error = stream_chunks(r)
    except Exception as e:
        return GenResult("", time.time() - t0, None, {"t_first": None, "t_last": t0}, t0, describe_error(e))
    dt = time.time() - t0
    if server_error:
        return GenResult("", dt, usage, timings, t0, server_error_message(server_error))
    if not text:
        return GenResult("", dt, usage, timings, t0, empty_stream_error(usage))
    print(report_line(model, text, dt, timings, usage, t0))
    return GenResult(text, dt, usage, timings, t0, None)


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
    resolve_models([args.model], False, base_url=args.base_url, api_key=api_key)
    res = bench(args.model, args.prompt, base_url=args.base_url, api_key=api_key)
    if res.error:
        print(f"{args.model}: failed: {res.error}")
    elif (res.usage or {}).get("completion_tokens") is None:
        # The run happened; the number this tool exists for did not.
        print(f"{args.model}: {NO_USAGE} — no tok/s to report")
    sys.exit(0 if not res.error and (res.usage or {}).get("completion_tokens") is not None else 1)


if __name__ == "__main__":
    main()
