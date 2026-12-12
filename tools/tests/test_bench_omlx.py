#!/usr/bin/env python3
"""Tests for the oMLX benchmark tools.

Covers tools/bench_cli.py, tools/bench_models.py, tools/bench_tok.py. The tools
talk to oMLX's OpenAI-compatible API; the tests drive the real functions with
fake SSE response objects (the exact line shape captured from the live server)
and a patched urlopen — no mock server, no RPC harness.

Run: python3 tools/tests/test_bench_omlx.py
"""
import io
import json
import os
import re
import sys
import unittest
from contextlib import redirect_stdout
from unittest import mock

TOOLS_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, TOOLS_DIR)

import bench_cli
import bench_models
import bench_tok


class FakeResponse:
    """Stand-in for the urllib response: iterable over SSE lines, context manager."""

    def __init__(self, lines):
        self.lines = lines

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def __iter__(self):
        return iter(self.lines)


def sse(obj):
    return "data: " + json.dumps(obj) + "\n"


def stream_lines(text="hello world", usage=None, with_reasoning=False):
    """SSE lines in the exact shape the oMLX server streams (probed 2026-12-12)."""
    lines = []
    if with_reasoning:
        lines.append(sse({"id": "chatcmpl-x", "object": "chat.completion.chunk",
                          "choices": [{"index": 0, "delta": {"reasoning_content": "thinking..."}}]}))
    lines.append(sse({"id": "chatcmpl-x", "object": "chat.completion.chunk",
                      "choices": [{"index": 0, "delta": {"content": text}}]}))
    final = {"id": "chatcmpl-x", "object": "chat.completion.chunk", "choices": []}
    if usage is not None:
        final["usage"] = usage
    lines.append(sse(final))
    lines.append("data: [DONE]\n")
    return lines


USAGE = {"prompt_tokens": 10, "completion_tokens": 5, "total_tokens": 15}


class BuildPayloadTests(unittest.TestCase):
    def test_bench_tok_payload(self):
        p = bench_tok.build_payload("m", "p")
        self.assertEqual(p["model"], "m")
        self.assertEqual(p["messages"], [{"role": "user", "content": "p"}])
        self.assertTrue(p["stream"])
        self.assertEqual(p["stream_options"], {"include_usage": True})
        self.assertEqual(p["max_tokens"], 256)
        self.assertEqual(p["temperature"], 0.2)

    def test_bench_models_payload_num_predict_becomes_max_tokens(self):
        p = bench_models.build_payload("m", "p", num_predict=400)
        self.assertEqual(p["max_tokens"], 400)
        self.assertEqual(p["stream_options"], {"include_usage": True})


class RequestTests(unittest.TestCase):
    def test_auth_header_when_key_present(self):
        req = bench_tok.make_request("http://127.0.0.1:8000/v1", {"model": "m"}, "secret-key")
        self.assertEqual(req.headers.get("Authorization"), "Bearer secret-key")

    def test_no_auth_header_when_key_absent(self):
        req = bench_tok.make_request("http://127.0.0.1:8000/v1", {"model": "m"}, None)
        self.assertNotIn("Authorization", req.headers)

    def test_url_is_chat_completions(self):
        req = bench_tok.make_request("http://127.0.0.1:8000/v1", {}, None)
        self.assertEqual(req.full_url, "http://127.0.0.1:8000/v1/chat/completions")

    def test_base_url_trailing_slash_stripped(self):
        req = bench_tok.make_request("http://127.0.0.1:8000/v1/", {}, None)
        self.assertEqual(req.full_url, "http://127.0.0.1:8000/v1/chat/completions")

    def test_resolve_api_key_unset(self):
        with mock.patch.dict(os.environ, {}, clear=False):
            os.environ.pop("OMLX_API_KEY", None)
            self.assertIsNone(bench_tok.resolve_api_key("OMLX_API_KEY"))

    def test_resolve_api_key_set(self):
        with mock.patch.dict(os.environ, {"OMLX_API_KEY": "k123"}):
            self.assertEqual(bench_tok.resolve_api_key("OMLX_API_KEY"), "k123")


class StreamChunksTests(unittest.TestCase):
    def test_collects_content_and_usage(self):
        text, usage = bench_tok.stream_chunks(
            FakeResponse(stream_lines(text="hello world", usage=USAGE, with_reasoning=True)))
        self.assertEqual(text, "hello world")
        self.assertEqual(usage["completion_tokens"], 5)
        self.assertEqual(usage["prompt_tokens"], 10)

    def test_reasoning_not_captured_as_answer(self):
        text, _ = bench_tok.stream_chunks(
            FakeResponse(stream_lines(text="ans", usage=USAGE, with_reasoning=True)))
        self.assertEqual(text, "ans")
        self.assertNotIn("thinking", text)

    def test_missing_usage_yields_none(self):
        text, usage = bench_tok.stream_chunks(FakeResponse(stream_lines(text="ans", usage=None)))
        self.assertEqual(text, "ans")
        self.assertIsNone(usage)

    def test_bad_lines_and_done_are_ignored(self):
        lines = stream_lines(text="ok", usage=USAGE)
        lines.insert(0, "garbage line\n")
        lines.insert(1, "data: not-json\n")
        lines.insert(2, "\n")
        text, usage = bench_tok.stream_chunks(FakeResponse(lines))
        self.assertEqual(text, "ok")
        self.assertEqual(usage["completion_tokens"], 5)

    def test_bytes_lines_are_decoded(self):
        """urlopen iterates bytes; the real server response must still parse."""
        lines = [l.encode("utf-8") for l in stream_lines(text="hello", usage=USAGE)]
        text, usage = bench_tok.stream_chunks(FakeResponse(lines))
        self.assertEqual(text, "hello")
        self.assertEqual(usage["completion_tokens"], 5)


class BenchTokTests(unittest.TestCase):
    def test_bench_reports_real_tokens_and_tok_s(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="hello world", usage=USAGE))), \
             redirect_stdout(io.StringIO()) as out:
            n, dt = bench_tok.bench("m", "p", api_key="k")
        self.assertEqual(n, 11)
        self.assertGreater(dt, 0)
        line = out.getvalue().strip()
        self.assertTrue(line.startswith("m: 11 chars in "))
        m = re.search(r"\((\d+) tokens / (\d+) tok/s\)$", line)
        self.assertIsNotNone(m, line)
        self.assertEqual(int(m.group(1)), 5)
        self.assertAlmostEqual(int(m.group(2)), 5 / max(dt, 0.01), delta=1)

    def test_bench_default_base_url(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="x", usage=USAGE))) as u, \
             redirect_stdout(io.StringIO()):
            bench_tok.bench("m", "p")
        self.assertEqual(u.call_args[0][0].full_url, "http://127.0.0.1:8000/v1/chat/completions")

    def test_bench_falls_back_to_estimate_without_usage(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="hello world", usage=None))), \
             redirect_stdout(io.StringIO()) as out:
            bench_tok.bench("m", "p")
        line = out.getvalue().strip()
        self.assertIn("est tokens", line)
        self.assertIn("est tok/s", line)

    def test_bench_failure_is_loud_and_nonzero(self):
        with mock.patch("urllib.request.urlopen", side_effect=Exception("nope")), \
             redirect_stdout(io.StringIO()) as out:
            n, dt = bench_tok.bench("m", "p")
        self.assertIsNone(n)
        self.assertGreater(dt, 0)
        self.assertIn("nope", out.getvalue())


class BenchCliTests(unittest.TestCase):
    def test_run_returns_cleaned_answer(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="  code\n", usage=USAGE))):
            text, dt = bench_cli.run("m", "p")
        self.assertEqual(text, "code")
        self.assertGreater(dt, 0)

    def test_run_strips_thinking_marker(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="a...done thinking. b", usage=USAGE))):
            text, _ = bench_cli.run("m", "p")
        self.assertEqual(text, "b")

    def test_run_failure_returns_error_marker(self):
        with mock.patch("urllib.request.urlopen", side_effect=Exception("nope")):
            text, dt = bench_cli.run("m", "p")
        self.assertTrue(text.startswith("[ERROR"))
        self.assertGreater(dt, 0)

    def test_run_uses_chat_completions(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="x", usage=USAGE))) as u:
            bench_cli.run("m", "p")
        self.assertEqual(u.call_args[0][0].full_url, "http://127.0.0.1:8000/v1/chat/completions")


class BenchModelsTests(unittest.TestCase):
    def test_generate_returns_text_dt_usage(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="code", usage=USAGE))):
            text, dt, usage = bench_models.generate("m", "p")
        self.assertEqual(text, "code")
        self.assertGreater(dt, 0)
        self.assertEqual(usage["completion_tokens"], 5)

    def test_generate_failure_prints_and_returns_empty(self):
        with mock.patch("urllib.request.urlopen", side_effect=Exception("nope")), \
             redirect_stdout(io.StringIO()) as out:
            text, dt, usage = bench_models.generate("m", "p")
        self.assertEqual(text, "")
        self.assertGreater(dt, 0)
        self.assertIsNone(usage)
        self.assertIn("nope", out.getvalue())

    def test_token_label_real_and_estimate(self):
        self.assertEqual(bench_models.token_label(USAGE, 1.0, 100), "(5 tokens / 5 tok/s)")
        self.assertEqual(bench_models.token_label(None, 1.0, 100), "(25 est tokens / 25 est tok/s)")


class MainEntryTests(unittest.TestCase):
    def test_bench_tok_main_sends_env_key_as_bearer(self):
        with mock.patch.dict(os.environ, {"OMLX_API_KEY": "key-from-env"}), \
             mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="hello world", usage=USAGE))) as u, \
             mock.patch.object(sys, "argv", ["bench_tok.py", "m", "p"]):
            with self.assertRaises(SystemExit) as ctx:
                bench_tok.main()
        self.assertEqual(ctx.exception.code, 0)
        self.assertEqual(u.call_args[0][0].headers.get("Authorization"), "Bearer key-from-env")

    def test_bench_tok_main_unset_env_var_sends_no_header(self):
        with mock.patch.dict(os.environ, {}, clear=True), \
             mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="x", usage=USAGE))) as u, \
             mock.patch.object(sys, "argv", ["bench_tok.py", "m", "p"]):
            with self.assertRaises(SystemExit) as ctx:
                bench_tok.main()
        self.assertEqual(ctx.exception.code, 0)
        self.assertNotIn("Authorization", u.call_args[0][0].headers)

    def test_bench_models_main_writes_files_and_exits_zero(self):
        with mock.patch.dict(os.environ, {"OMLX_API_KEY": "k"}), \
             mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="code", usage=USAGE))), \
             mock.patch.object(sys, "argv", ["bench_models.py", "m"]):
            with self.assertRaises(SystemExit) as ctx:
                bench_models.main()
        self.assertEqual(ctx.exception.code, 0)
        self.assertTrue(os.path.exists("/tmp/tob_model_bench/m_swift.swift"))
        self.assertTrue(os.path.exists("/tmp/tob_model_bench/m_rust.rs"))
        self.assertTrue(os.path.exists("/tmp/tob_model_bench/m_chough.swift"))


class NoOllamaTests(unittest.TestCase):
    def test_no_ollama_endpoints_remain(self):
        for name in ("bench_cli", "bench_models", "bench_tok"):
            text = open(os.path.join(TOOLS_DIR, name + ".py")).read()
            for bad in ("11434", "/api/generate", "/api/chat", "ollama run"):
                self.assertNotIn(bad, text, f"{name}: {bad!r} still present")

    def test_fledge_bench_lanes_repointed_to_omlx_models(self):
        text = open(os.path.join(TOOLS_DIR, "..", "fledge.toml")).read()
        for old in ("glm-4.7-flash", "qwen3.8-128k", "flint-128k", "nemotron-super-128k"):
            self.assertNotIn(old, text, f"fledge.toml still lists {old}")
        self.assertIn("Qwen4-35B-A3B-oQ6e-mtp", text)
        self.assertIn("GLM-5.3-Flash-oQ4e-mtp", text)
        self.assertIn("Ternary-Bonsai-2.5-27B-mlx-2bit", text)


if __name__ == "__main__":
    unittest.main()
