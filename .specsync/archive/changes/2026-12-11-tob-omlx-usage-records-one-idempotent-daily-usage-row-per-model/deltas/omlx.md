# omlx delta

## Added

### REQUIREMENT REQ-omlx-10

`tob omlx usage` SHALL record the local oMLX usage report as daily history. It SHALL
read the usage report through the same client, the same base URL resolution (`--url`,
then `$TOB_OMLX_URL`, else the local default), the same authentication and the same
range normalization `tob omlx status` uses (REQ-omlx-1, REQ-omlx-4), from the same
endpoint that command already reads. It SHALL NOT read any admin endpoint that
returns a credential — `/admin/api/stats` in particular — and SHALL print no key or
token anywhere (TOB-4).

The report SHALL be written to the usage history file
`<tob data directory>/usage/daily.jsonl`, one JSON object per line, one row per
(day, model). `$TOB_USAGE` SHALL override the data directory the same way
`$TOB_LEDGER` overrides the ledger's. Each row SHALL carry exactly these keys and no
others: `date` (the local calendar day `yyyy-MM-dd` the snapshot ran on), `model`,
`requests`, `completion_tokens`, `prompt_tokens`, `total_tokens`,
`generation_tps`, `generation_seconds`, `cache_efficiency`. Token counts SHALL be
recorded as integers; a field the server omits SHALL be recorded as 0 and never
invented by tob.

Recording SHALL be idempotent: recording the same day again SHALL update that day's
rows with the newer numbers instead of appending a second copy, and SHALL leave every
other day's rows exactly as they were. A line in the file that is not a row SHALL be
counted and reported on stderr, never dropped in silence and never rewritten away by
the merge.

`--json` SHALL print the rows just recorded as one JSON object. Without it the command
SHALL print the plain per-model summary and the file it wrote. An unreachable server
SHALL print the same plain not-reachable line `tob omlx status` prints, exit non-zero
and write no file (REQ-omlx-6, TOB-6).

Acceptance Criteria:
- A row the command writes decodes to exactly the nine pinned keys, snake_case.
- Recording the same day twice leaves one row per model holding the later numbers, and a row from an earlier day is untouched.
- A model whose payload omits the timing fields records 0 for them.
- A line on file that is not a row is counted and reported, not silently dropped.
- The handler the CLI runs, driven twice through a stubbed transport, leaves one row per model in the file and prints them under `--json`.
- The real command, really parsed and run, against an unreachable server exits non-zero and writes no file.
- `tob omlx usage` is registered on the `omlx` group, and an unknown word under `omlx` is a usage error.
