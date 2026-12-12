# Changelog — the oMLX benchmark tools report the server's numbers

- **Fixed**: `bench_cli.py` threw the parsed `usage` block away, so the tool the
  fledge bench lanes actually run reported no tokens and no tok/s at all. Every
  task line and the speed line now print them (REQ-omlx-11).
- **Fixed**: the model list was a hardcoded name. `--all` now benches what
  `GET /v1/models` reports, a requested model the server does not hold is
  warned about, and the hardcoded list is used only when the server cannot
  answer — loudly (REQ-omlx-11).
- **Fixed**: tok/s was `completion_tokens` over the whole request, connect and
  queueing included. The rate now comes from the server's own measurement
  (`usage.generation_tokens_per_second`, `generation_duration`,
  `time_to_first_token`, `prompt_tokens_per_second`) and the line says
  `server`; a server that reports none of it falls back to the client's
  first-content-delta interval and the line says `measured`. Measured against
  the live server this matters: oMLX delivers a short completion in one to
  five SSE chunks, so the client's interval read 0.001s for GLM's 75-token
  reply — 4100 tok/s — while the server reported 1.03s and 72.67 tok/s.
- **Removed**: the `chars/4` token estimate. A server that reports no usage now
  prints `usage: not reported by server` and the tool exits 1 instead of
  printing a number it invented (REQ-omlx-11, TOB-4).
- **Fixed**: a stream that carried no content exited 0 and wrote an empty
  artifact. It is now a failure with the cause named — on the live server both
  reasoning models spend the whole token cap on reasoning for the coding tasks,
  and the line now says so.
- **Fixed**: a failed run wrote `[ERROR: ...]` into the artifact file next to
  real model output. Failures print and are counted; no file is written.
- **Added**: `--outdir` on both bench tools, so a run's artifacts do not land
  in the shared `/tmp/tob_model_bench`, and a case file,
  `.chough/cases/omlx.bench-omlx.cases.toml`, binding four REQ-omlx-11 cases
  to `tools/tests/test_bench_omlx.py` (29 → 50 tests).
- **Fixed (round 2)**: `bench_models.py` counted a failure and exited 1 without ever printing it — an
  all-reasoning 200 looked like a silent zero-chars line. It now prints the cause per task and for
  the speed line, the way `bench_cli.py` does, and two tests pin that path.
- **Fixed (round 2)**: a client-clock second was printed unlabelled beside a server-labelled rate.
  The request's wall time now reads `in 9.5s wall` when the rate comes from the server, and a
  generation interval the client measured reads `generation 8.40s measured`; the server's own
  `generation_duration` prints unlabelled. Mixing the two clocks on one line is how a 0.001s
  flush came to read as 4100 tok/s.
