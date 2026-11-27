---
spec: pi.spec.md
---

# Pi — requirements

The Pi extensions in `pi-extensions/`: `tob.ts` (`/tob`, `/image`, `/voice`),
`omlx-status.ts` (`/omlx` live overlay), `context-usage.ts` (`/context`, `/usage`), plus
the test file `tob.test.ts`. They are TypeScript — the permitted ecosystem exception
(TOB-7) — and they drive the installed `tob` binary at `~/.local/bin/tob`; they contain
no generation logic of their own.

## Requirements

### REQ-pi-1 — `/tob` command

`/tob <args>` SHALL run the `tob` binary with the given arguments and report the result
in the Pi chat: on success it notifies stdout (trimmed; `(no output)` when empty); on
failure it notifies stderr (falling back to stdout) plus `[exit N]`, as an error. The
argument string is split into argv tokens with a quote-aware splitter (double and single
quotes group words; whitespace splits; `--` is forwarded through). Execution has a
10-minute timeout and a working indicator while running. The command's static
description SHALL list the current top-level subcommands (with `vault`, without
`notes`).

Acceptance criteria:
- `/tob env` produces the same text as `tob env` in a terminal.
- `/tob omlx status --range 7d` forwards the flags intact.
- A failing command (e.g. `/tob vault bogus`) shows the error plus the exit code.
- Satisfies TOB-3.

### REQ-pi-2 — `/tob` with no arguments (picker)

Bare `/tob` SHALL open a selector listing every displayed subcommand from
`tob --experimental-dump-help` (format `<name> — <abstract>`), and running the selected
entry. Satisfies TOB-3.

Acceptance criteria:
- The picker shows the current subcommand set as dumped by the installed binary — a new
  `tob` subcommand appears in the picker without any extension change.
- Cancelling the picker runs nothing.

### REQ-pi-3 — `/tob` Tab completion from tob's own help

Completions for `/tob` SHALL be generated from `tob --experimental-dump-help`, fetched
once and cached for the session (a failed or unparseable dump is not cached — the next
completion retries it). The completion engine SHALL:

- complete subcommand names (unique partial matches keep walking deeper; ambiguous
  partials yield no completion);
- complete option and flag names, long (`--x`) matching long names only and short (`-x`)
  short names only, case-insensitively, prefix-based;
- complete option *values* through a resolver for the known cases:
  `image.generate --model` → names from `tob image list-models --json`;
  `omlx.status --range` → `today | yesterday | 7d | 30d | 90d | month`;
  `voice.speak --voice` → names from `tob voice list-voices`;
  `context.* --domain` → domains parsed (`• <name>` lines) from
  `tob context list-domains`;
- support the `--opt=value` form (completing the value part);
- never suggest `--version` or `--help`;
- after a `--` token, offer no option or subcommand completions at all;
- return each item's `value` as the **full replacement argument text** (finished tokens
  re-joined, whitespace-quoted where needed) with a trailing space when more can follow —
  Pi's `applyCompletion` replaces everything after the slash command with it.

Acceptance criteria:
- Pinned by the node:test suite in `pi-extensions/tob.test.ts` (fixtures, not the live
  binary): subcommand walking (`omlx st` → `omlx status `), flag completion
  (`--j` → `--json `), option-value completion for model/out/range, `--model=sd` value
  form, positionals before options, `--` suppression, `--version`/`--help` filtering, and
  dump-retry-after-failure. Satisfies TOB-3, TOB-9.

### REQ-pi-4 — `/image` command

`/image <prompt> [--model <m>] [--out <dir>]` SHALL generate an image through the
installed `tob` binary with a model picker:

- Arguments are parsed by a pure parser: `--model`/`-m` and `--out`/`-o` (space or `=`
  forms) set the model/output dir; `--` ends option parsing; any other `-*` token is an
  error (`unknown option …; /image takes --model and --out`); an option with no value (or
  a value starting with `-`) errors (`<opt> needs a value`); remaining tokens join into
  the prompt.
- No prompt → ask via an input prompt (cancelling shows the usage line).
- No model → show a picker built from `tob image list-models --json`
  (`<name> — <label|repo> (installed)` for installed models); cancelling aborts.
- Then run `tob image generate --model <m> [--out <dir>] -- <prompt>` (the `--` protects
  prompts starting with `-`), with a 20-minute timeout.
- On success, if `tob` printed `[tob image] saved: <path>`, open that file with `open`
  and notify the opened path.

Acceptance criteria:
- `/image a cat` with a chosen model execs exactly
  `image generate --model <m> -- a cat`; `/image a cat --out /tmp/x --model sdxl`
  carries `--out` through; `/image -- -40 degree sunset` forwards the dash-prompt intact.
  All pinned in `pi-extensions/tob.test.ts` against a fake `pi` host.
- Unknown options and value-less options notify the error and exec nothing.
- Satisfies TOB-3.

### REQ-pi-5 — `/voice` command

`/voice <text> [--voice <v>]` SHALL speak text through the installed `tob` binary:

- Arguments are parsed by a pure parser: `--voice`/`-v` (space or `=` forms) sets the
  voice; `--` ends option parsing; any other `-*` token is an error; remaining tokens
  join into the text; a voice with no value errors.
- No text → ask via an input prompt.
- No voice → list voices from `tob voice list-voices` (parsed by a pure parser of
  `say -v ?` lines: `<Name> <locale> # …`), and show a picker; the list call is skipped
  entirely when `--voice` is given.
- Then run `tob voice speak --voice <v> -- <text>` and notify the result (stdout, or
  stderr + `[exit N]`).

Acceptance criteria:
- `/voice hello --voice Daniel` execs exactly one command:
  `voice speak --voice Daniel -- hello` (no list call).
- `/voice hello` execs `voice list-voices` then `voice speak --voice <picked> -- hello`.
  Pinned in `pi-extensions/tob.test.ts`. Satisfies TOB-3.

### REQ-pi-6 — `/omlx` live overlay

`/omlx [range] [style]` SHALL open a live dashboard overlay in Pi built from
`tob omlx status --json --range <range>`, refreshed every 5 s. Ranges:
`today | yesterday | 7d | 30d | 90d | month` (default `today`; single-key shortcuts
`t/y/7/3/9/m`); bar styles: `level | rainbow | mono` (default `level`, remembered for the
Pi process; `c` cycles). Unknown words notify a usage warning and do nothing. In
non-TUI modes the command SHALL fall back to printing the plain report from
`tob omlx status --range <range>`.

The overlay SHALL show (body sections, in order): a Memory bar (used/max GiB, percent,
free-GiB line); a Models table (id shortened to drop the `-oQ…e-mtp` quant suffix, size,
native context, *in-Pi* context window read from `~/.pi/agent/models.json`
`providers.omlx.models[].contextWindow`, last-used time); Usage for the selected range
(totals, cache efficiency, read/write tok/s, per-model share bars; "Usage stats are off
on the server." when the server reports it so); Right now (running/waiting); SSD cache
(used/max with an explicit error line when over the cap, noting the cap is not enforced).

Interaction: everything is a button (click, or Tab/Left-Right + Enter); `r` refreshes;
mouse wheel / Up-Down / Page keys scroll; Esc/`q` closes. The header shows version,
status dot, uptime, and the last update time; the overlay is 90 % wide, min 76, max 94 %
tall. No API key or Keychain value is ever displayed. Satisfies TOB-3, TOB-4.

Acceptance criteria:
- Range tabs and style buttons work from both mouse and keyboard.
- Server down: the body shows the fetch error line; the overlay stays usable and
  refresh keeps retrying.
- Pi context column: a model listed in `models.json` shows its Pi window; one not listed
  shows `-`.

### REQ-pi-7 — `/context` and `/usage`

`/context` and `/usage` SHALL show how much of the active model's context window the
current Pi session uses: `<provider>/<model>` name, a 24-cell `█`/`░` bar, the
percentage, and `<used> of <window> used, <left> left` (sizes abbreviated M/k). When
usage is unknown it SHALL say so with the hint that it appears after the next reply
(e.g. right after `/compact`). The bar is styled `warning` at ≥ 85 % usage, `info`
below. Session-wide token totals stay in Pi's built-in `/session`.

Acceptance criteria:
- Mid-session: the notify shows the model id, a sensible percent, and matching used/left
  numbers.
- Freshly compacted session: the "usage shows after the next reply" message.

## Constraints

- **Local only (TOB-5).** The extensions exec only the local `tob` binary, `open`, and
  read two local files (`~/.pi/agent/models.json`, and indirectly whatever `tob` reads).
  No direct network calls.
- **Never print a secret (TOB-4).** `/omlx` renders only the `--json` report fields;
  the key never appears.
- **Install path.** The live extensions are `tob.ts`, `omlx-status.ts`,
  `context-usage.ts`, copied by `fledge run install` into `~/.pi/agent/extensions/`
  (`tob.test.ts` is test-only and not installed).
- **Host-free parsers.** Every parser (`splitArgs`, `completeFromDump`,
  `parseImageArgs`, `parseVoiceArgs`, `parseImageModels`, `parseVoiceNames`) is a pure
  exported function taking data, not the Pi host — so tests run under `node --test`
  without Pi (TOB-9).
- **Timeouts.** Help dump 30 s; list calls 15 s; `/tob` runs 10 min; `/image` runs
  20 min.

## Out of Scope

- The `tob` commands themselves — core/omlx/image modules; the extensions are thin
  clients and pickers over them.
- Pi's built-in `/session` token accounting.
- Any writing of Pi configurations or the models registry: `models.json` is read-only
  here.

### REQ-pi-8

The `/image` command SHALL run the spawned generation command as the
leader of its own process group on POSIX platforms, and SHALL signal
SIGTERM to that whole process group — not only the direct child — when
the user cancels (Esc/abort) or when the command's timeout fires, so that
every descendant of the generation stops with the cancel. When the group
no longer exists (the command already exited) or the platform cannot
signal a process group, the kill SHALL fall back to signalling the direct
child and SHALL NOT throw out of the kill path. On non-POSIX platforms
the spawn SHALL stay plain and the direct-child kill SHALL be used. The
rest of the `/image` contract of REQ-pi-4 (argument parsing, model
picker, the 20-minute timeout, the saved-line open, the "Image cancelled"
notification, exit-code reporting with 124 on timeout) SHALL be
unchanged: a command that exits on its own still resolves with its own
code and `killed` false, and no signal SHALL be sent on the normal path.
Satisfies TOB-3 and TOB-9.

Acceptance Criteria:
- The extension test drives the real runner with a fake command whose own
  child keeps running: on abort and separately on a short timeout, both
  the direct child and its grandchild are dead (no signal survives to
  them), and the result carries the killed flag (124 on timeout).
- A normal-exit fake command resolves with its code and `killed` false,
  and an abort fired after the exit throws nothing out of the kill path.
- Pinned in `pi-extensions/tob.test.ts` (run by `fledge run test-pi`).

