# Changelog — tob omlx usage: the daily usage snapshot

- **Added**: `tob omlx usage` records the local oMLX usage report as daily
  history — one JSON row per (day, model) in
  `~/.local/share/tob/usage/daily.jsonl` (`$TOB_USAGE` overrides the
  directory, the way `$TOB_LEDGER` does for the ledger). The row carries
  exactly `date`, `model`, `requests`, `completion_tokens`, `prompt_tokens`,
  `total_tokens`, `generation_tps`, `generation_seconds` and
  `cache_efficiency`; counts are integers and a field the server omits is
  recorded as `0`, never invented. Running it again the same day updates
  that day's rows with the newer numbers instead of appending a copy, and
  leaves other days alone; a line on file that is not a row is counted and
  reported on stderr rather than dropped in silence. `--json` prints the rows
  written. It reads the same usage report through the same client, key and
  `--range` vocabulary as `tob omlx status`, never calls the
  credential-bearing `/admin/api/stats`, prints no secret, and against an
  unreachable server prints the plain not-reachable line, exits 1 and writes
  no file (REQ-omlx-10, TOB-4, TOB-6).
