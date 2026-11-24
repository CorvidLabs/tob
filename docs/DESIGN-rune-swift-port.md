# Design: the rune Ruby → Swift port

- **Status:** design only — quest **q-13**, subquest **q-13-1** (tob issue **#35**); task prepared, no
  product code in this change.
- **Companion:** [`DESIGN-harness-layer.md`](./DESIGN-harness-layer.md) — the trait this port must let
  the `RuneHarness` backend satisfy.
- **Grounding:** the Ruby implementation in [`lib/rune/`](../lib/rune/) and the design record
  [`docs/HLD.md`](./HLD.md). Where this port and the HLD disagree, the HLD is descriptive of the Ruby
  source and wins until the Swift port is written; the parity table below is the authoritative
  translation checklist.

## 1. Purpose and context

`rune` is the second backend of the Harness trait (#35). The trait design in
[`DESIGN-harness-layer.md`](./DESIGN-harness-layer.md) requires a backend whose spawn/read/wait/ls/kill
behave like the Ruby implementation's. The Swift port therefore has to carry the behaviour, not just
the shape, or the trait will be a lie the first time a settle decision is wrong.

The port is a port of behaviour that was measured against real agent CLIs and hardened over many
review rounds. That is the constraint: parity is not cosmetic.

## 2. Module layout

Proposed Swift layout — a `RuneKit` module that holds the ported library, organised the way the HLD
organises the Ruby modules, plus two structural additions the task names:

- **`RuneKit`** — the port. Mirrors the HLD module table:
  - `cli` — `CLI`, `Command`, `Result`, `Renderer`, `Help`, version command.
  - `pty_runner` — `PTYRunner`, `RunCommand`, `Script`, `SignalHandler`, `UTF8StreamDecoder`,
    `OutputLimiter`, `ExecArgv`.
  - `watch` — `PTYWatcher`, `WatchCommand`.
  - `session` — `Store`, `Supervisor`, `PendingSend`, `Client`, `Attachment`, `Transcript`,
    `PromptScanner`.
  - `parsers` — `TextSanitizer`, `ScreenRenderer`/`Screen`, `PromptDetector`, `TableParser`,
    `KeyValueParser`, `CharacterWidth`.
- **`AppState`** — where session/process/agent state lives. In the Ruby port this is the supervisor's
  in-memory state plus the on-disk store; in Swift it is modelled as an actor (or a set of actors) so
  the event-loop single-threadedness of the Ruby design can be expressed without threads. The
  conductor-facing state (transcript cursor, pending send, settle facts, liveness) lives here.
- **`Fork`** — where process handling needs it. Process spawn/kill/reap logic (the PTY master, the
  process group, the bounded waits) is a distinct concern from session state, so it gets its own type
  rather than being spread through the state actor.

The `_supervise` pattern — a detached supervisor process that owns the PTY and serves the control
socket — maps to a dedicated child-process supervisor (process, not thread, in Swift), because a
supervisor that outlives the CLI call that started it is a process-level concept.

## 3. Ruby → Swift feature parity table

| Area | Ruby implementation | Swift translation | Status of the port |
|---|---|---|---|
| **run** | `pty_runner.rb` `PTYRunner`, `run_command.rb` `RunCommand`, `script.rb` `Script`, `exec_argv.rb`, `signal_handler.rb`, `utf8_stream_decoder.rb`, `output_limiter.rb` | Swift `PTYRunner`, `RunCommand`, `Script`, `SignalHandler`, `UTF8StreamDecoder`, `OutputLimiter`, `ExecArgv` | ported as designed |
| PTY spawn | `PTY.spawn(env, *ExecArgv.for_spawn(...))`, `Timeout.timeout`, traps via `SignalHandler.with_traps` | Swift `Process` + PTY (no stdlib PTY today; RuneKit must provide one); `Timeout`/`Process` equivalents | ported |
| argv fidelity | single-element array with `argv: true` becomes `[cmd, cmd]` so it never routes through `/bin/sh` | same rule in Swift (`Process` exec) | ported |
| ANSI strip | `TextSanitizer::ANSI_REGEX` — full ECMA-48 CSI/OSC/DCS/charset/two-byte grammar | `NSRegularExpression` with the same patterns | ported |
| Pager disable | env `PAGER=cat`, `GIT_PAGER=cat` | `Process` env | ported |
| Duration | `CLOCK_MONOTONIC`, `duration_ms` rounded to 2 | monotonic clock | ported |
| Prompt detection | `PromptDetector` + `PromptScanner` (last non-blank line; positive-only patterns; shell-PS1 shapes; agent REPLs mostly not matched, so advisory) | same, ported | ported |
| `--max-output` / `--tail` | `OutputLimiter.truncate_middle` (head+tail, elision marker, multibyte-safe, escape-resync window 512) / `tail_lines` (CR/LF/CRLF-aware) | same algorithms in Swift | ported |
| `--separate-streams` | stdout PTY + stderr pipe, multiplexed with `IO.select` | Swift multiplexing | ported |
| **parsers** | `text_sanitizer`, `screen_renderer`+`screen`, `prompt_detector`, `table_parser`, `key_value_parser`, `character_width` | same modules ported | ported |
| **script DSL** | `Script` steps: `wait_for`, `send_keys`, `pause` | Swift `Script` | ported |
| **watch** | `pty_watcher.rb` `PTYWatcher`, `watch_command.rb` `WatchCommand` | Swift `PTYWatcher`, `WatchCommand` | ported |
| watch NDJSON events | `start`, `output`, `timeout`, `idle_timeout`, `interrupted`, `exit` | same event names in Swift | ported |
| watch raw passthrough | raw-mode input thread, `wait_readable(0.2)`, window-size sync, `--log`, `--timeout`, `--idle-timeout`, agent mode → stderr, EPIPE → kill | Swift | ported |
| **session** | `supervisor.rb`, `pending_send.rb`, `transcript.rb`, `store.rb`, `client.rb`, `attachment.rb`, `prompt_scanner.rb` | Swift `Supervisor`, `PendingSend`, `Transcript`, `Store`, `Client`, `Attachment` | ported |
| send-and-settle | cursor at send; Enter = `\r` as a separate delayed write (`SUBMIT_DELAY` 0.25 s); never settle before the CR; echo is not an answer; `--wait-for-regex` bounded to 256 KB window / 32 KB scan span, 0.25 s match budget; settle = quiet for `settle_ms` (800) after output past the echo; `--no-wait` → `{sent, waited:false, cursor}` | ported |
| session ops | control protocol: `send`, `status`, `attach`, `resize`, `stop`, unknown op; one JSON request line in / one reply out; 2 s read timeout, 1 MB request cap; idle-client reap; outbox 4 MB; attach backlog 64 KB; reply drain 2 s; stop 3 s + 3 s | Swift over UNIX socket / in-proc | ported |
| bounded transcripts | `MAX_LOG_BYTES` 32 MB rotate to `LOG_KEEP_BYTES` 8 MB; `HARD_LOG_CEILING` 64 MB; torn writes (`TORN_MARKER`); `truncated` gaps; cursors through gaps; `--since`; grep | Swift file store | ported |
| stop / archive | kill process group, bounded waits, meta states, archive moves dir | Swift | ported |
| **Result / Renderer / CLI** | `result.rb`, `renderer.rb`, `cli.rb`, `command.rb`, `help.rb` | same | ported |

Parity is judged per area by the same tests the Ruby side has: golden transcripts from real runs.

## 4. Swift concurrency notes

- **Actors for session state.** The Ruby supervisor is single-threaded by design (one `IO.select`
  loop; a blocking handler would deadlock the PTY drain). In Swift this becomes an actor with a serial
  executor (or an equivalent queue-bound actor). The conductor-facing state — transcript window, pending
  send, settle facts, liveness — is actor state; anything crossing the boundary (client replies, output
  arrival) must be `Sendable`.
- **The event loop** becomes the actor's execute loop; PTY reads and control replies stay off-thread
  via the actor's executor, preserving the ordering invariants (outbox per peer, ordered writes).
- **`Fork`** owns process spawn/kill/reap; it must keep the bounded-wait semantics (SIGKILL → bounded
  reap with PTY drain, because a SIGKILLed PTY child with unread output wedges permanently on macOS).
- **Send and settle** stays a pure decision procedure (`PendingSend`) handed facts by the loop; it must
  remain IO-free and actor-independent so it can be unit-tested without a process.
- **Apple PTY APIs.** Swift has no stdlib PTY today; RuneKit provides the PTY (via `Process` plus a PTY
  bridge, or the platform primitives). CI runs on Ubuntu, so the port must not be macOS-only in its PTY
  construction.
- **Signals.** `SIGINT`/`SIGTERM` forwarding with burst window, abort-after-two, grace, SIGKILL, bounded
  reap with drain — ported as a Swift signal layer.
- **Bounded waits everywhere** — timeouts, idle, settle, reply drain, stop, rotation retries; no
  unbounded blocking on the critical path.

## 5. Migration / parity test plan

- **Golden transcripts from the Ruby implementation.** Capture real runs (the repo's own dogfooding
  harnesses under `harnesses/` — `transcript_gaps.rb`, `renderer_gaps.rb`, `whole_record_sweep.rb`,
  `wrap_reassembly.rb`, …) and store golden NDJSON transcripts / transcript bytes as fixtures.
- **Parity matrix:** `run` (clean_output, raw_output, exit_code, duration_ms, prompt_detected,
  bounding fields), parsers (sanitizer/screen/prompt/table/keyvalue), script, watch (NDJSON event
  sequence), session (ops replies, settle outcomes, transcript bounds).
- **Golden test:** same input bytes → same Swift result/status/screen as the recorded Ruby result.
- **Real-path testing:** run the Ruby CLI for real, capture; run the Swift implementation, compare.
  Pure logic (sanitizer, limiter, `PendingSend`, `Echo`) is tested with fakes; the PTY-spawning command
  is tested with a fake object standing in for the process, and the handler is exercised the way the CLI
  calls it.
- **Migration order:** parsers → result/renderer → pty_runner → watch → session → CLI, each gated by
  its parity fixture before the next lands.

## 6. Open questions / non-goals

- Whether the port starts from the library surface or from the CLI surface (the trait needs library
  surface; the parity gate is at the library boundary).
- Whether `ScreenRenderer`/`Screen` port verbatim or gets a Swift-native rewrite (xterm reference
  fidelity notes live in `docs/HLD.md` §12 and the known limitations).
- Whether the control protocol moves over a UNIX socket in Swift (it already is one) or becomes an
  in-proc actor boundary.
- Non-goals: no new features, no behaviour drift, no provider-layer work (#34), no Chough/quest
  lifecycle changes in this change.
