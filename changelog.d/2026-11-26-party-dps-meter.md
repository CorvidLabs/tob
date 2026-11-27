# 2026-11-26 — party DPS meter for tob

`tob agent status` now samples the live Herdr terminals (`hc ls` + one `hc read`
per live terminal) together with the oMLX usage report (`usage.models`), aggregates
the per-seat generation tok/s into one party DPS, and renders it as a text line plus
a `dps` object under `--json`.

Covered by the TobKit party-DPS tests (fake seat fixtures, per-character averaging,
live-seat combination) and a real-path decode of an oMLX usage payload through the
JSON decoder.
