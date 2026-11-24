# Design: the rune Ruby → Swift port

agent_review: pass  # council delta round 9 (Astra + Fable)
human_review: approved  # Leif, pi chat, 2026-11-24: 'I approve'

- **Status:** design only — quest **q-13**, subquest **q-13-1** (tob issue **#35**); task prepared, no
  product code in this change. **Re-scoped:** the port is re-scoped to the rune repository's own port
  and is **later** (deferred per the adopted sequencing).
- **Companion:** [`DESIGN-harness-layer.md`](./DESIGN-harness-layer.md) — the trait this port must let
  the `RuneHarness` backend satisfy.
- **Grounding:** the Ruby implementation in the **rune** repository (`lib/rune/`, `docs/HLD.md` there —
  this repository does not hold them) and the design record `docs/HLD.md` of that repository. The
  port is **re-scoped to the rune repository's own port** and is **later** (deferred per the adopted
  sequencing). Where this port and the HLD disagree, the HLD is descriptive of the Ruby source and
  wins until the Swift port is written; the parity table below is the authoritative translation
  checklist.

## 1. Purpose and context

`rune` is the second backend of the Harness trait (#35). The trait design in
[`DESIGN-harness-layer.md`](./DESIGN-harness-layer.md) requires a backend whose spawn/send/read/wait/ls/kill
behave like the Ruby implementation's. The Swift port therefore has to carry the behaviour, not just
the shape, or the trait will be a lie the first time a settle decision is wrong.

**Scope note (re-scoped):** the trait the port must satisfy needs only the **session core** (spawn,
read, wait, ls, kill, session ops, send-and-settle, bounded transcripts, stop/archive) plus the
**screen renderer** — not the whole rune surface. Everything else the Ruby CLI does is out of scope
for the trait-side port.

The port is a port of behaviour that was measured against real agent CLIs and hardened over many
review rounds. That is the constraint: parity is not cosmetic.

## 2. Module layout

Proposed Swift layout — a `RuneKit` module that holds the port, organised the way the HLD
organises the Ruby modules, plus two structural additions the task names:

- **`RuneKit`** — the port. Mirrors the HLD module table, **in scope:**
  - `pty_runner` — `PTYRunner`, `RunCommand`, `Script`, `SignalHandler`, `UTF8StreamDecoder`,
    `OutputLimiter`, `ExecArgv`.
  - `session` — `Store`, `Supervisor`, `PendingSend`, `Client`, `Attachment`, `Transcript`,
    `PromptScanner`.
  - `parsers` — `TextSanitizer`, `ScreenRenderer`/`Screen`, `PromptDetector`, `TableParser`,
    `KeyValueParser`, `CharacterWidth`.
  - **In scope besides the above:** `result.rb` → Swift `Result` (the envelope harness §2.3
    consumes).
  - **Out of scope for the trait-side port** (Fable delta round 2): `cli` (`CLI`, `Command`,
    `Renderer`, `Help`, version command) and `watch` (`PTYWatcher`, `WatchCommand`, NDJSON
    events, raw passthrough) stay Ruby-only; the trait consumes the session core through its Swift
    API, not through a ported CLI or watcher.
- **`AppState`** — where session/process/agent state lives. In the Ruby port this is the supervisor's
  in-memory state plus the on-disk store; in Swift it is modelled as an actor (or a set of actors) so
  the event-loop single-threadedness of the Ruby design can be expressed without threads. The
  conductor-facing state (transcript cursor, pending send, settle facts, liveness) lives here.
- **`ProcessKit`** — where process handling needs it. Process spawn/kill/reap logic (the PTY master, the
  process group, the bounded waits) is a distinct concern from session state, so it gets its own type
  rather than being spread through the state actor. Named `ProcessKit`, not `Fork` — the
  async-parallelize package called `Fork` (0xLeif) is not process spawning, and the component name
  would collide.

  **PTY spawn primitive — OPEN DESIGN.** Measured so far: Swift `Process` + PTY yields no
  controlling terminal (`tty ?? …` fails, `/dev/tty` fails) and `fork()` is unavailable in Swift
  6.4.2, so the spawn primitive is undecided.

The `_supervise` pattern — a detached supervisor process that owns the PTY and serves the control
socket — maps to a dedicated child-process supervisor (process, not thread, in Swift), because a
supervisor that outlives the CLI call that started it is a process-level concept.

## 3. Ruby → Swift feature parity table

| Area | Ruby implementation | Swift translation | Status of the port |
|---|---|---|---|
| **run** | `pty_runner.rb` `PTYRunner`, `run_command.rb` `RunCommand`, `script.rb` `Script`, `exec_argv.rb`, `signal_handler.rb`, `utf8_stream_decoder.rb`, `output_limiter.rb` | Swift `PTYRunner`, `RunCommand`, `Script`, `SignalHandler`, `UTF8StreamDecoder`, `OutputLimiter`, `ExecArgv` | mechanism: named (PTYRunner, RunCommand, Script, SignalHandler, UTF8StreamDecoder, OutputLimiter, ExecArgv) |
| PTY spawn | `PTY.spawn(env, *ExecArgv.for_spawn(...))`, `Timeout.timeout`, traps via `SignalHandler.with_traps` | Swift `Process` + PTY (no stdlib PTY today; RuneKit must provide one); `Timeout`/`Process` equivalents | mechanism: OPEN DESIGN (Process + PTY; measured: no controlling terminal; fork() unavailable in Swift 6.4.2) |
| argv fidelity | single-element array with `argv: true` becomes `[cmd, cmd]` so it never routes through `/bin/sh` | same rule in Swift (`Process` exec) | mechanism: named (ExecArgv argv-fidelity) |
| ANSI strip | `TextSanitizer::ANSI_REGEX` — full ECMA-48 CSI/OSC/DCS/charset/two-byte grammar | byte-oriented equivalent of the Ruby grammar (scrub-then-strip, byte offsets; patterns hand-translated, verified against the Ruby fixture corpus, not assumed identical) | mechanism: named (TextSanitizer + translated patterns, fixture-verified) |
| Pager disable | env `PAGER=cat`, `GIT_PAGER=cat` | `Process` env | mechanism: named (env passthrough) |
| Duration | `CLOCK_MONOTONIC`, `duration_ms` rounded to 2 | monotonic clock | mechanism: named (monotonic clock) |
| Prompt detection | `PromptDetector` + `PromptScanner` (last non-blank line; positive-only patterns; shell-PS1 shapes; agent REPLs mostly not matched, so advisory) | same algorithms, mechanism: named (PromptDetector + PromptScanner) |
| `--max-output` / `--tail` | `OutputLimiter.truncate_middle` (head+tail, elision marker, multibyte-safe, escape-resync window 512) / `tail_lines` (CR/LF/CRLF-aware) | same algorithms in Swift | mechanism: named (OutputLimiter + tail_lines) |
| `--separate-streams` | stdout PTY + stderr pipe, multiplexed with `IO.select` | Swift multiplexing | mechanism: named (multiplex stdout PTY + stderr) |
| **parsers** | `text_sanitizer`, `screen_renderer`+`screen`, `prompt_detector`, `table_parser`, `key_value_parser`, `character_width` | same modules, mechanism: named (sanitizer/screen/prompt/table/keyvalue) |
| **script DSL** | `Script` steps: `wait_for`, `send_keys`, `pause` | Swift `Script` | mechanism: named (Script DSL) |
| **session** | `supervisor.rb`, `pending_send.rb`, `transcript.rb`, `store.rb`, `client.rb`, `attachment.rb`, `prompt_scanner.rb` | Swift `Supervisor`, `PendingSend`, `Transcript`, `Store`, `Client`, `Attachment` | mechanism: named (Supervisor + PendingSend + transcript/store/client/attachment) |
| send-and-settle | cursor at send; Enter = `\r` as a separate delayed write (`SUBMIT_DELAY` 0.25 s); never settle before the CR; echo is not an answer; `--wait-for-regex` bounded to 256 KB window / 32 KB scan span, 0.25 s match budget; settle = quiet for `settle_ms` (800) after output past the echo; `--no-wait` → `{sent, waited:false, cursor}` | mechanism: named (PendingSend settle) |
| session ops | control protocol: `send`, `status`, `attach`, `resize`, `stop`, unknown op; one JSON request line in / one reply out; 2 s read timeout, 1 MB request cap; idle-client reap; outbox 4 MB; attach backlog 64 KB; reply drain 2 s; stop 3 s + 3 s | Swift over **UNIX socket — cross-process only** (see below) | mechanism: named (ops replies) |
| bounded transcripts | `MAX_LOG_BYTES` 32 MB rotate to `LOG_KEEP_BYTES` 8 MB; `HARD_LOG_CEILING` 64 MB; torn writes (`TORN_MARKER`); `truncated` gaps; cursors through gaps; `--since`; grep | Swift file store | mechanism: named (transcript bounds) |
| stop / archive | kill process group, bounded waits, meta states, archive moves dir | Swift | mechanism: named (stop/archive) |
| **Result** | `result.rb` | Swift `Result` (the envelope harness §2.3 consumes) | mechanism: named (Result) |
| ~~Renderer / CLI / Command / Help~~ | `renderer.rb`, `cli.rb`, `command.rb`, `help.rb` | **out of scope** (CLI surface stays Ruby-only; parity captures its behaviour) | — |

Parity is judged per area by the same tests the Ruby side has: golden transcripts from real runs.

## 4. Swift concurrency notes

- **Actors for session state.** The Ruby supervisor is single-threaded by design (one `IO.select`
  loop; a blocking handler would deadlock the PTY drain). In Swift this becomes an actor with a serial
  executor (or an equivalent queue-bound actor). The conductor-facing state — transcript window, pending
  send, settle facts, liveness — is actor state; anything crossing the boundary (client replies, output
  arrival) must be `Sendable`.
- **The event loop** becomes the actor's execute loop; PTY reads and control replies stay off-thread
  via the actor's executor. The ordering invariants (outbox per peer, ordered writes) survive actor
  **reentrancy** — the Ruby finding — on two axes (Fable delta round 2): (a) **reply atomicity** —
  every reply is built into a local buffer and enqueued in one synchronous step after the last
  `await`, so a reentrant tick cannot interleave into a half-written reply; (b) **tick ordering** —
  the loop processes exactly one event per tick, and the `await` points inside a tick are an
  enumerated, closed set (PTY read, client reply, stop signal), each followed by a single
  synchronous commit step; a tick re-entered at any of those points sees the outbox either empty or
  fully enqueued, never partially, so cross-tick ordering matches the Ruby single-threaded loop.

- **Byte offsets, not UTF-16.** `NSRegularExpression` (Swift) reports `NSRange` in UTF-16 code
  units while the Ruby originals use byte/character offsets over binary strings; every screen-table
  and sanitizer index the port carries must be defined over **bytes** (data-as-[UInt8]) with
  wrap/truncate math over byte positions, so it cannot drift between Ruby and Swift (Fable delta
  residual F6). The parity rule, checked against `text_sanitizer.rb`: the Ruby regex bodies span
  **any byte** (`[^\a\e]*` for OSC, `[^\e]*` for DCS/SOS/PM/APC) — a title like
  `\e]0;✳ task\a` is stripped whole, bytes ≥ 0x80 included, and on
  `\e]0;title\a hello \a world` the real OSC class leaves ` hello \a world`
  (the misquoted `[^\e]*` would leave only ` world`). A match may not start or end
  mid-UTF-8-sequence. The Ruby sanitizer itself is a plain `gsub` — on invalid UTF-8 it
  **raises** `ArgumentError`, which rune avoids by scrubbing upstream
  (`UTF8StreamDecoder#scrub`, then `Transcript`). The Swift port must therefore be
  **scrub-then-strip**, byte-for-byte like Ruby.
- **`ProcessKit`** owns process spawn/kill/reap; it must keep the bounded-wait semantics (SIGKILL → bounded
  reap with PTY drain, because a SIGKILLed PTY child with unread output wedges permanently on macOS).
- **Send and settle** stays a pure decision procedure (`PendingSend`) handed facts by the loop; it must
  remain IO-free and actor-independent so it can be unit-tested without a process.
- **Apple PTY APIs.** Swift has no stdlib PTY today; RuneKit provides the PTY (via `Process` plus a
  PTY bridge, or the platform primitives). CI for the port runs in **the rune repository's own**
  `[self-hosted, macOS]` runner — not tob's CI — since the port is deferred to its own repo (Fable
  delta residual F7); the runner label in that repo's `ci.yml` must pin macOS, so the port is not
  constrained to Linux in its PTY construction.
- **Signals.** `SIGINT`/`SIGTERM` forwarding with burst window, abort-after-two, grace, SIGKILL, bounded
  reap with drain — mechanism: named (Swift signal layer).
- **Bounded waits everywhere** — timeouts, idle, settle, reply drain, stop, rotation retries; no
  unbounded blocking on the critical path.

## 5. Migration / parity test plan

- **Golden transcripts from the Ruby implementation.** Capture real runs (the repo's own dogfooding
  harnesses under `harnesses/` — `transcript_gaps.rb`, `renderer_gaps.rb`, `whole_record_sweep.rb`,
  `wrap_reassembly.rb`, …) and store golden NDJSON transcripts / transcript bytes as fixtures. The
  golden transcripts must not copy bugs: a fixture captured from a Ruby build that carried a defect
  (the measured `--separate-streams` case routed a single-element argv through `sh` and exited 0
  instead of 127) would enshrine the defect.
- **Parity via the RSpec suite.** The ~584 RSpec examples plus the `PendingSend` tick traces are the
  real parity asset, not hand-written fixtures.
- **Observable behaviors kept in the parity checklist:** concurrent same-name starts (one owner),
  socket path length, attach JSON-ack-to-raw-stream handshake, partial escape-sequence withholding,
  **reply shapes for the full control surface — the session-ops (`SessionCommand`:
  send/status/attach/resize/stop/unknown) replies plus the `Result` envelope `run` returns** (the
  Ruby CLI's start/read/list/archive replies are the parity *capture* surface; the CLI itself stays
  Ruby-only) (Astra delta
  residual A7), and **resize applied to the attached stream after the JSON ack — over the separate
  control connection attach requires** (once the attached socket carries raw bytes, resize/status
  ride a second connection; the checklist pairs every resize case with that connection setup);
  real CLI processes, not fake children.
- **Parity matrix (in-scope rows only):** `run` (clean_output, raw_output, exit_code, duration_ms,
  prompt_detected, bounding fields), parsers (sanitizer/screen/prompt/table/keyvalue), script,
  `SessionCommand` ops replies + settle outcomes + transcript bounds. `watch` is out of scope (the
  deferred session core does not depend on it — the migration order below no longer routes through
  watch).
- **Golden test:** same input bytes → same Swift result/status/screen as the recorded Ruby result.
- **Real-path testing:** run the Ruby CLI for real, capture; run the Swift implementation, compare.
  Pure logic (sanitizer, limiter, `PendingSend`, `Echo`) is tested with fakes. For the PTY-spawning
  command, parity is captured against the **real Ruby CLI process**; the Swift side's unit tests may
  use a fake process object only for the handler's own logic, and the handler is exercised the way
  the CLI calls it (the fake never replaces the real-process parity comparison — Astra delta
  residual A7).
- **Migration order:** parsers → result envelope (`Result`, no CLI renderer) → pty_runner → session-core (send/status/attach/
  resize/stop over the UNIX socket), each gated by its parity fixture before the next lands; no CLI
  stage (out of scope).

## 6. Open questions / non-goals

- ~~Whether the port starts from the library surface or from the CLI surface~~ — **decided**
  (Astra delta round 4): the library surface only. The trait needs library surface; the CLI stays
  Ruby-only and serves as the parity capture surface; the parity gate is at the library boundary.
- Whether `ScreenRenderer`/`Screen` port verbatim or gets a Swift-native rewrite (xterm reference
  fidelity notes live in `docs/HLD.md` §12 and the known limitations).
- ~~Whether the control protocol moves over a UNIX socket in Swift or becomes an in-proc actor
  boundary~~ — **decided** (Astra delta residual A3): it stays a **UNIX socket**, cross-process.
  The detached supervisor outlives the tob invocation that started it (the harness design's
  ownership model), so a *second* tob invocation must be able to reach it — `wait(turn:)` on a
  launch turn, reconnect, teardown. An in-proc actor boundary cannot serve another process; the
  actor is the supervisor's internal state holder behind the socket endpoint, not an alternative
  to it.
- **Open:** coexistence with the Ruby rune (shared `RUNE_HOME` / socket protocol) — undecided.
- **Adopted, not open:** the port belongs to the rune repository, scheduled later (deferred per the adopted
  sequencing).
- **Open:** the PTY spawn primitive (see §2).
- Non-goals: no new features, no behaviour drift, no provider-layer work (#34), no Chough/quest
  lifecycle changes in this change.

## Handoff

Re-scoped to the rune repository's own port and deferred to a later change; the trait needs only the
session core plus the screen renderer; the PTY spawn primitive is an open design; parity is via the
~584 RSpec examples plus `PendingSend` tick traces, with the observable behaviors kept in the parity
checklist; coexistence with the Ruby rune is open; every "ported" claim now reads "mechanism: <named or
open>". The deferral itself is adopted (council sequencing, Leif's "yes continue"); the coexistence
call is the remaining human decision.
