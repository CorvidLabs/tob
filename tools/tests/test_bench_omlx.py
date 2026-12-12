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
import tempfile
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

    def __init__(self, lines, body=None):
        self.lines = lines
        self.body = body or {}

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def __iter__(self):
        return iter(self.lines)

    def read(self):
        return json.dumps(self.body).encode()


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
        text, usage, _, _ = bench_tok.stream_chunks(
            FakeResponse(stream_lines(text="hello world", usage=USAGE, with_reasoning=True)))
        self.assertEqual(text, "hello world")
        self.assertEqual(usage["completion_tokens"], 5)
        self.assertEqual(usage["prompt_tokens"], 10)

    def test_reasoning_not_captured_as_answer(self):
        text, _, _, _ = bench_tok.stream_chunks(
            FakeResponse(stream_lines(text="ans", usage=USAGE, with_reasoning=True)))
        self.assertEqual(text, "ans")
        self.assertNotIn("thinking", text)

    def test_missing_usage_yields_none(self):
        text, usage, _, _ = bench_tok.stream_chunks(FakeResponse(stream_lines(text="ans", usage=None)))
        self.assertEqual(text, "ans")
        self.assertIsNone(usage)

    def test_bad_lines_and_done_are_ignored(self):
        lines = stream_lines(text="ok", usage=USAGE)
        lines.insert(0, "garbage line\n")
        lines.insert(1, "data: not-json\n")
        lines.insert(2, "\n")
        text, usage, _, _ = bench_tok.stream_chunks(FakeResponse(lines))
        self.assertEqual(text, "ok")
        self.assertEqual(usage["completion_tokens"], 5)

    def test_first_and_last_content_are_timed(self):
        """B3: the stream carries the interval tok/s is measured over."""
        _, _, timings, _ = bench_tok.stream_chunks(
            FakeResponse(stream_lines(text="hello", usage=USAGE)))
        self.assertIsNotNone(timings["t_first"], "the first content delta is timed")
        self.assertGreaterEqual(timings["t_last"], timings["t_first"])

    def test_empty_stream_has_no_first_delta(self):
        _, _, timings, _ = bench_tok.stream_chunks(FakeResponse(["data: [DONE]\n"]))
        self.assertIsNone(timings["t_first"])

    def test_the_servers_own_rate_wins_over_the_clients_clock(self):
        """Measured on the live server 2026-12-12: oMLX sends a short
        completion in a couple of chunks, so the client interval read 0.001s
        for 75 tokens (4100 tok/s) while the server said 72.67."""
        usage = dict(USAGE, generation_tokens_per_second=72.67, generation_duration=1.03)
        m = bench_tok.generation_metrics(usage, {"t_first": 10.0, "t_last": 10.001}, 1.2)
        self.assertEqual(m["source"], "server")
        self.assertAlmostEqual(m["tps"], 72.67)
        self.assertAlmostEqual(m["generation"], 1.03)

    def test_a_rate_is_derived_when_the_server_gives_only_the_duration(self):
        usage = dict(USAGE, generation_duration=2.0)
        m = bench_tok.generation_metrics(usage, {"t_first": None, "t_last": None}, 9.0)
        self.assertEqual(m["source"], "server")
        self.assertAlmostEqual(m["tps"], 2.5)

    def test_the_client_clock_is_the_fallback_and_says_so(self):
        m = bench_tok.generation_metrics(USAGE, {"t_first": 1.0, "t_last": 3.0}, 5.0)
        self.assertEqual(m["source"], "measured")
        self.assertAlmostEqual(m["tps"], 2.5)

    def test_ttft_and_prefill_come_from_the_server_when_it_reports_them(self):
        usage = dict(USAGE, time_to_first_token=0.07, prompt_tokens_per_second=29.4)
        line = bench_tok.report_line("m", "abc", 1.0, {"t_first": 99.0}, usage, 0.0)
        self.assertIn("ttft 0.07s", line)
        self.assertIn("29.4 tok/s prefill", line)
        self.assertNotIn("99.00", line, "the client clock is not printed over the server's")

    def test_a_server_labelled_line_never_carries_an_unlabelled_client_second(self):
        """Round 2 minor: the request's wall time and a client-measured
        interval are the client's clock; beside a server rate they say so."""
        usage = dict(USAGE, generation_tokens_per_second=72.67)
        line = bench_tok.report_line("m", "abc", 9.5, {"t_first": 1.0, "t_last": 9.4}, usage, 0.0)
        self.assertIn("in 9.5s wall", line)
        self.assertIn("72.7 tok/s server", line)
        self.assertIn("generation 8.40s measured", line,
                      "the interval the client measured is labelled as its own")

    def test_a_server_duration_is_printed_without_a_client_label(self):
        usage = dict(USAGE, generation_tokens_per_second=72.67, generation_duration=1.03)
        line = bench_tok.report_line("m", "abc", 9.5, {"t_first": 1.0, "t_last": 9.4}, usage, 0.0)
        self.assertIn("generation 1.03s", line)
        self.assertNotIn("generation 1.03s measured", line)

    def test_generation_falls_back_to_the_request_for_one_chunk(self):
        one = {"t_first": 10.0, "t_last": 10.001}
        self.assertAlmostEqual(bench_tok.generation_seconds(one, 5.0), 0.001)
        self.assertAlmostEqual(
            bench_tok.generation_seconds({"t_first": None, "t_last": 1.0}, 5.0), 5.0,
            "a single chunk has no interval, so the request is the honest fallback")
        self.assertAlmostEqual(bench_tok.generation_seconds(None, 2.5), 2.5)

    def test_bytes_lines_are_decoded(self):
        """urlopen iterates bytes; the real server response must still parse."""
        lines = [l.encode("utf-8") for l in stream_lines(text="hello", usage=USAGE)]
        text, usage, _, _ = bench_tok.stream_chunks(FakeResponse(lines))
        self.assertEqual(text, "hello")
        self.assertEqual(usage["completion_tokens"], 5)

    def test_server_error_chunk_is_captured(self):
        """N6: a JSON chunk with no choices but an error is captured, not dropped."""
        lines = [sse({"error": {"message": "no such model", "type": "not_found"}}), "data: [DONE]\n"]
        text, usage, _, error = bench_tok.stream_chunks(FakeResponse(lines))
        self.assertEqual(text, "")
        self.assertIsNone(usage)
        self.assertEqual(error, {"message": "no such model", "type": "not_found"})

    def test_server_error_message_uses_the_chunk_message(self):
        self.assertEqual(bench_tok.server_error_message({"message": "no such model"}), "no such model")
        self.assertEqual(bench_tok.server_error_message("plain"), "plain")


class BenchTokTests(unittest.TestCase):
    def test_bench_reports_real_tokens_and_tok_s(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="hello world", usage=USAGE))), \
             redirect_stdout(io.StringIO()) as out:
            res = bench_tok.bench("m", "p", api_key="k")
        self.assertEqual(len(res.text), 11)
        self.assertGreater(res.dt, 0)
        line = out.getvalue().strip()
        self.assertTrue(line.startswith("m: 11 chars in "), line)
        m = re.search(r"\((\d+) tokens / ([\d.]+) tok/s (\w+)\)", line)
        self.assertIsNotNone(m, line)
        self.assertEqual(int(m.group(1)), 5)
        self.assertGreater(float(m.group(2)), 0)
        self.assertEqual(m.group(3), "measured", "a server that reports no rate is labelled")
        self.assertIn("prompt 10 tok", line, "minor 12: prompt_tokens is surfaced")
        self.assertIn("ttft ", line, "B3: time to first token is printed separately")
        self.assertIn("generation ", line)

    def test_bench_default_base_url(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="x", usage=USAGE))) as u, \
             redirect_stdout(io.StringIO()):
            bench_tok.bench("m", "p")
        self.assertEqual(u.call_args[0][0].full_url, "http://127.0.0.1:8000/v1/chat/completions")

    def test_bench_is_loud_when_the_server_reports_no_usage(self):
        """M4: no estimate. A missing usage is printed as missing."""
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="hello world", usage=None))), \
             redirect_stdout(io.StringIO()) as out:
            res = bench_tok.bench("m", "p")
        line = out.getvalue().strip()
        self.assertIn("usage: not reported by server", line)
        self.assertNotIn("est tokens", line)
        self.assertNotIn("est tok/s", line)
        self.assertNotIn("chars/4", line)

    def test_bench_tok_main_exits_nonzero_without_usage(self):
        """M4: the exit code says the number this tool exists for did not arrive."""
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="hello world", usage=None))), \
             mock.patch("bench_tok.list_models", return_value=["m"]), \
             redirect_stdout(io.StringIO()), \
             mock.patch.object(sys, "argv", ["bench_tok.py", "m", "p"]):
            with self.assertRaises(SystemExit) as ctx:
                bench_tok.main()
        self.assertEqual(ctx.exception.code, 1)

    def test_bench_failure_is_loud_and_nonzero(self):
        with mock.patch("urllib.request.urlopen", side_effect=Exception("nope")), \
             redirect_stdout(io.StringIO()) as out:
            res = bench_tok.bench("m", "p")
        self.assertEqual(res.text, "")
        self.assertIn("nope", res.error)
        self.assertGreater(res.dt, 0)
        self.assertEqual(out.getvalue(), "", "bench reports through its result; main prints it")

    def test_bench_tok_main_prints_a_failure_and_exits_nonzero(self):
        with mock.patch("urllib.request.urlopen", side_effect=Exception("nope")), \
             mock.patch("bench_tok.list_models", return_value=["m"]), \
             redirect_stdout(io.StringIO()) as out, \
             mock.patch.object(sys, "argv", ["bench_tok.py", "m", "p"]):
            with self.assertRaises(SystemExit) as ctx:
                bench_tok.main()
        self.assertEqual(ctx.exception.code, 1)
        self.assertIn("nope", out.getvalue())


class BenchCliTests(unittest.TestCase):
    def test_run_returns_cleaned_answer(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="  code\n", usage=USAGE))):
            res = bench_cli.run("m", "p")
        self.assertEqual(res.text, "code")
        self.assertGreater(res.dt, 0)
        self.assertIsNone(res.error)

    def test_run_keeps_an_answer_that_merely_mentions_the_old_marker(self):
        """Minor 15, fixed with the rewrite: the "...done thinking." cut was an
        Ollama-era hack. oMLX delivers reasoning as delta.reasoning_content,
        which stream_chunks never captures, so the only answers this could hit
        are ones that legitimately contain the phrase — and it truncated them."""
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="a...done thinking. b", usage=USAGE))):
            res = bench_cli.run("m", "p")
        self.assertEqual(res.text, "a...done thinking. b")

    def test_run_failure_comes_back_as_an_error_not_as_answer_text(self):
        """M6: the answer never carries the failure, so nothing can write it
        into an artifact file as if it were model output."""
        with mock.patch("urllib.request.urlopen", side_effect=Exception("nope")):
            res = bench_cli.run("m", "p")
        self.assertEqual(res.text, "")
        self.assertIn("nope", res.error)
        self.assertGreater(res.dt, 0)

    def test_an_all_reasoning_stream_says_so(self):
        """Measured live 2026-12-12: Qwen4 spent a 400-token cap entirely on
        reasoning. The error names the cause instead of looking like a bug."""
        usage = dict(USAGE, completion_tokens=400,
                     completion_tokens_details={"reasoning_tokens": 400})
        self.assertIn("400 of 400 completion tokens were reasoning",
                      bench_tok.empty_stream_error(usage))
        self.assertEqual(bench_tok.empty_stream_error(USAGE), "the stream carried no content")

    def test_run_on_an_empty_stream_is_a_failure(self):
        """M5: a 200 whose deltas carry no content is not a result."""
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(["data: [DONE]\n"])):
            res = bench_cli.run("m", "p")
        self.assertEqual(res.text, "")
        self.assertIsNotNone(res.error, "an empty answer fails instead of exiting 0")

    def test_run_uses_chat_completions(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="x", usage=USAGE))) as u:
            bench_cli.run("m", "p")
        self.assertEqual(u.call_args[0][0].full_url, "http://127.0.0.1:8000/v1/chat/completions")

    def test_run_surfaces_a_server_error_chunk_loudly(self):
        """N6: a server error chunk is a failure with the server's message, not an empty answer."""
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse([sse({"error": {"message": "no such model"}})])):
            res = bench_cli.run("m", "p")
        self.assertEqual(res.text, "")
        self.assertIn("no such model", res.error)


class BenchModelsTests(unittest.TestCase):
    def test_generate_returns_text_dt_usage(self):
        with mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="code", usage=USAGE))):
            res = bench_models.generate("m", "p")
        self.assertEqual(res.text, "code")
        self.assertGreater(res.dt, 0)
        self.assertEqual(res.usage["completion_tokens"], 5)
        self.assertIsNone(res.error)

    def test_generate_failure_returns_empty_and_error(self):
        with mock.patch("urllib.request.urlopen", side_effect=Exception("nope")):
            res = bench_models.generate("m", "p")
        self.assertEqual(res.text, "")
        self.assertGreater(res.dt, 0)
        self.assertIsNone(res.usage)
        self.assertIn("nope", res.error)

    def test_token_label_is_the_server_number_or_the_loud_absence(self):
        """M4: REQ-omlx-11 takes the count from usage. There is no estimate."""
        m = bench_tok.generation_metrics(USAGE, {"t_first": 1.0, "t_last": 2.0}, 2.0)
        self.assertEqual(bench_models.token_label(USAGE, m), "(5 tokens / 5.0 tok/s measured)")
        self.assertEqual(bench_models.token_label(None, m), "usage: not reported by server")
        self.assertEqual(bench_models.token_label({}, m), "usage: not reported by server")


class MainEntryTests(unittest.TestCase):
    def test_bench_tok_main_sends_env_key_as_bearer(self):
        with mock.patch.dict(os.environ, {"OMLX_API_KEY": "key-from-env"}), \
             mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="hello world", usage=USAGE))) as u, \
             mock.patch("bench_tok.list_models", return_value=["m"]), \
             redirect_stdout(io.StringIO()), \
             mock.patch.object(sys, "argv", ["bench_tok.py", "m", "p"]):
            with self.assertRaises(SystemExit) as ctx:
                bench_tok.main()
        self.assertEqual(ctx.exception.code, 0)
        self.assertEqual(u.call_args[0][0].headers.get("Authorization"), "Bearer key-from-env")

    def test_bench_tok_main_unset_env_var_sends_no_header(self):
        with mock.patch.dict(os.environ, {}, clear=True), \
             mock.patch("urllib.request.urlopen",
                        return_value=FakeResponse(stream_lines(text="x", usage=USAGE))) as u, \
             mock.patch("bench_tok.list_models", return_value=["m"]), \
             redirect_stdout(io.StringIO()), \
             mock.patch.object(sys, "argv", ["bench_tok.py", "m", "p"]):
            with self.assertRaises(SystemExit) as ctx:
                bench_tok.main()
        self.assertEqual(ctx.exception.code, 0)
        self.assertNotIn("Authorization", u.call_args[0][0].headers)

    def test_bench_models_main_writes_files_and_exits_zero(self):
        """Finding 11: the test writes into its own temp directory, never the
        shared /tmp/tob_model_bench a real run owns."""
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.dict(os.environ, {"OMLX_API_KEY": "k"}), \
                 mock.patch("urllib.request.urlopen",
                            return_value=FakeResponse(stream_lines(text="code", usage=USAGE))), \
                 mock.patch("bench_tok.list_models", return_value=["m"]), \
                 redirect_stdout(io.StringIO()), \
                 mock.patch.object(sys, "argv", ["bench_models.py", "m", "--outdir", tmp]):
                with self.assertRaises(SystemExit) as ctx:
                    bench_models.main()
            self.assertEqual(ctx.exception.code, 0)
            self.assertEqual(sorted(os.listdir(tmp)),
                             ["m_chough.swift", "m_rust.rs", "m_swift.swift"])


class ModelListTests(unittest.TestCase):
    """B2: REQ-omlx-11 — the model list comes from GET /v1/models."""

    def test_list_models_reads_the_data_array(self):
        body = {"data": [{"id": "glm", "object": "model"}, {"id": "qwen"}, "bonsai"]}
        with mock.patch("urllib.request.urlopen", return_value=FakeResponse([], body=body)) as u:
            self.assertEqual(bench_tok.list_models("http://127.0.0.1:8000/v1", "k"),
                             ["glm", "qwen", "bonsai"])
        req = u.call_args[0][0]
        self.assertEqual(req.full_url, "http://127.0.0.1:8000/v1/models")
        self.assertEqual(req.headers.get("Authorization"), "Bearer k")

    def test_list_models_sends_no_header_without_a_key(self):
        with mock.patch("urllib.request.urlopen", return_value=FakeResponse([], body={"data": []})) as u:
            bench_tok.list_models()
        self.assertNotIn("Authorization", u.call_args[0][0].headers)

    def test_all_takes_the_servers_list(self):
        with mock.patch("bench_tok.list_models", return_value=["a", "b"]):
            self.assertEqual(bench_tok.resolve_models(["zz"], True), ["a", "b"])

    def test_a_no_arg_run_uses_the_servers_ids(self):
        """B2: no-argument lanes bench what GET /v1/models reports, not a guess."""
        with mock.patch("bench_tok.list_models", return_value=["a", "b"]):
            self.assertEqual(bench_tok.resolve_models([], False), ["a", "b"])

    def test_a_no_arg_run_falls_back_when_the_server_cannot_answer(self):
        with mock.patch("bench_tok.list_models", side_effect=OSError("refused")), \
             redirect_stdout(io.StringIO()) as out:
            self.assertEqual(bench_tok.resolve_models([], False), bench_tok.FALLBACK_MODELS)
        self.assertIn("falling back to the hardcoded list", out.getvalue())

    def test_a_requested_model_the_server_does_not_hold_is_warned_about(self):
        with mock.patch("bench_tok.list_models", return_value=["a"]), \
             redirect_stdout(io.StringIO()) as out:
            self.assertEqual(bench_tok.resolve_models(["a", "ghost"], False), ["a", "ghost"])
        self.assertIn("ghost is not in GET /v1/models", out.getvalue())

    def test_a_server_that_cannot_answer_falls_back_and_says_so(self):
        with mock.patch("bench_tok.list_models", side_effect=OSError("refused")), \
             redirect_stdout(io.StringIO()) as out:
            self.assertEqual(bench_tok.resolve_models([], False), bench_tok.FALLBACK_MODELS)
        printed = out.getvalue()
        self.assertIn("falling back to the hardcoded list", printed)
        self.assertIn("refused", printed)


class MainEntryBenchCliTests(unittest.TestCase):
    """Finding 10: the entry point the fledge lanes run was untested."""

    def _run_main(self, lines, argv_extra=(), models=("m",)):
        out = io.StringIO()
        with mock.patch.dict(os.environ, {"OMLX_API_KEY": "k"}), \
             mock.patch("urllib.request.urlopen", return_value=FakeResponse(lines)), \
             mock.patch("bench_tok.list_models", return_value=list(models)) as lm, \
             redirect_stdout(out), \
             mock.patch.object(sys, "argv", ["bench_cli.py", "m", *argv_extra]):
            with self.assertRaises(SystemExit) as ctx:
                bench_cli.main()
        return ctx.exception.code, out.getvalue(), lm

    def test_main_reports_tokens_and_writes_one_artifact_per_task(self):
        with tempfile.TemporaryDirectory() as tmp:
            code, printed, _ = self._run_main(
                stream_lines(text="struct TodoStore {}", usage=USAGE),
                argv_extra=["--outdir", tmp])
            self.assertEqual(code, 0, printed)
            self.assertIn("(5 tokens /", printed)
            self.assertEqual(sorted(os.listdir(tmp)),
                             ["m_chough.swift", "m_rust.rs", "m_swift.swift"])

    def test_main_exits_nonzero_when_a_stream_carries_no_content(self):
        """M5: an empty answer is a failure, not a 0 chars/s success."""
        with tempfile.TemporaryDirectory() as tmp:
            code, printed, _ = self._run_main(["data: [DONE]\n"], argv_extra=["--outdir", tmp])
            self.assertEqual(code, 1, printed)
            self.assertIn("no artifact written", printed)
            self.assertEqual(os.listdir(tmp), [], "M6: nothing is written for a failure")

    def test_main_writes_no_error_text_into_an_artifact(self):
        """M6: a failed run leaves no file that looks like model output."""
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.dict(os.environ, {"OMLX_API_KEY": "k"}), \
                 mock.patch("urllib.request.urlopen", side_effect=Exception("HTTP Error 401: Unauthorized")), \
                 mock.patch("bench_tok.list_models", return_value=["m"]), \
                 redirect_stdout(io.StringIO()), \
                 mock.patch.object(sys, "argv", ["bench_cli.py", "m", "--outdir", tmp]):
                with self.assertRaises(SystemExit) as ctx:
                    bench_cli.main()
            self.assertEqual(ctx.exception.code, 1)
            self.assertEqual(os.listdir(tmp), [])

    def test_main_exits_nonzero_when_the_server_reports_no_usage(self):
        with tempfile.TemporaryDirectory() as tmp:
            code, printed, _ = self._run_main(
                stream_lines(text="code", usage=None), argv_extra=["--outdir", tmp])
            self.assertEqual(code, 1, printed)
            self.assertIn("usage: not reported by server", printed)

    def test_main_asks_the_server_which_models_it_holds(self):
        with tempfile.TemporaryDirectory() as tmp:
            code, printed, lm = self._run_main(
                stream_lines(text="code", usage=USAGE),
                argv_extra=["--all", "--outdir", tmp], models=("glm", "qwen"))
        lm.assert_called_once()
        self.assertEqual(code, 0, printed)
        self.assertIn("===== glm =====", printed)
        self.assertIn("===== qwen =====", printed, "--all benches what the server holds")


class MainEntryBenchModelsFailureTests(unittest.TestCase):
    """bench_models.main had no failure path pinned: an all-reasoning 200 used
    to exit 1 printing a 0-chars line and never the cause."""

    def _run_main(self, lines, models=("m",), outdir=None):
        out = io.StringIO()
        with mock.patch.dict(os.environ, {"OMLX_API_KEY": "k"}), \
             mock.patch("urllib.request.urlopen", return_value=FakeResponse(lines)), \
             mock.patch("bench_tok.list_models", return_value=list(models)), \
             redirect_stdout(out), \
             mock.patch.object(sys, "argv", ["bench_models.py", "m", "--outdir", outdir]):
            with self.assertRaises(SystemExit) as ctx:
                bench_models.main()
        return ctx.exception.code, out.getvalue()

    def test_a_reasoning_only_run_prints_the_cause_and_writes_nothing(self):
        with tempfile.TemporaryDirectory() as tmp:
            usage = dict(USAGE, completion_tokens=256,
                         completion_tokens_details={"reasoning_tokens": 256})
            code, printed = self._run_main(stream_lines(text="", usage=usage), outdir=tmp)
            self.assertEqual(code, 1, printed)
            self.assertIn("256 of 256 completion tokens were reasoning", printed,
                          "the cause is printed, not only counted")
            self.assertIn("no artifact written", printed)
            self.assertEqual(os.listdir(tmp), [])

    def test_a_transport_failure_is_printed_with_its_detail(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = io.StringIO()
            with mock.patch.dict(os.environ, {"OMLX_API_KEY": "k"}), \
                 mock.patch("urllib.request.urlopen", side_effect=Exception("HTTP Error 503: busy")), \
                 mock.patch("bench_tok.list_models", return_value=["m"]), \
                 redirect_stdout(out), \
                 mock.patch.object(sys, "argv", ["bench_models.py", "m", "--outdir", tmp]):
                with self.assertRaises(SystemExit) as ctx:
                    bench_models.main()
            self.assertEqual(ctx.exception.code, 1)
            self.assertIn("failed in", out.getvalue())
            self.assertIn("503", out.getvalue())
            self.assertEqual(os.listdir(tmp), [])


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
