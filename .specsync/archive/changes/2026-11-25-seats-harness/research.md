# Research — seats-harness

- `Sources/TobKit/Shell.swift`: `Shell.run` currently reads pipes after
  `waitUntilExit()` — the measured 64-70 KB hang (60 KB ok, 70 KB hangs;
  pipe buffer fills, child blocks writing, parent waits for exit).
- `hc` 0.1.22 CLI facts (verified by both advisors against the installed
  binary): `hc send <t> <text>` positional, returns `{turn, status, started,
  wait}`, `--wait` blocks for settle; `hc wait <t>` has no `--turn`;
  `hc run --json` returns `first_message` with `sent`/`turn`/`reason`
  (template runs; `sent == false` -> `turn` null + `reason`).
- `hc run` inside tests: needs an isolated HC home; `hc --skill` documents
  the env vars (`HC_HOME`).
- Seat config target: `~/.config/tob/tob.toml` per the approved fresh-Mac
  mapping (provider doc §5.1 worked example).
