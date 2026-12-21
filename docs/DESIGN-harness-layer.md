# Design: the Swift Harness trait for tob

agent_review: pass  # council delta round 9 (Astra + Fable)
human_review: approved  # Leif, pi chat, 2026-11-24: 'I approve'

- **Status:** implemented (v0) — quest **q-13** design; implementation under quest **q-17**
  (seats-harness change, PR tob#37): `Sources/TobKit/Harness.swift` (six-op trait,
  TurnHandle, typed outcomes), `HerdrHarness.swift` (hc 0.1.22 backend), `Seat.swift`
  (explicit-only resolution), `tob harness` / `tob seat` CLI. Cross-process outcome
  persistence shipped in the same slices; the **Swift rune backend shipped 2026-12-04
  (#74)** — `RuneHarness` drives an in-process PTY session (`RuneSession`, send-and-settle,
  screen render), selectable by seat (`harness = "rune"` or `"rune-shell"`) in both
  `tob agent <seat> …` and `tob harness run`. PlainPTY remains the only deferred backend.
  Design fix round applied 2026-11-24: durable turn handle via `send`, detached supervisor
  ownership, protocol versioning, DEFERRED PlainPTY and Swift rune embed (since shipped).
- **Companion:** [`DESIGN-rune-swift-port.md`](./DESIGN-rune-swift-port.md) — the rune side of the
  second backend named here.
- **Alignment source:** [`tob/docs/ARCHITECTURE.md`](./ARCHITECTURE.md) at
  `f98c408` (`main`), the mermaid diagrams of the intended stack, the harness-trait diagram and the
  rune-port role. This document is written to be implemented *from*, not to restate: where the two
  disagree, the code and the task wording below win and the open-questions list records the residue.

## 1. Why this design exists

`tob` is the conductor: the human and the local agents talk to one CLI, and underneath it sit two
pluggable layers — the **AI provider layer** (#34, any model as a profile) and the **harness layer**
(#35, any agent-runtime as a profile). `tob/docs/ARCHITECTURE.md` already draws the intended stack
with both as profiles:

```mermaid
flowchart TB
    subgraph tob["tob — the orchestrator tool"]
        CLI["tob CLI<br/>(quests · parties · agent status<br/>vault · context · dashboard)"]
        RPG["Character layer<br/>profiles: level · xp · skills · stats<br/>(evidence-fed, #33)"]
        ORCH["Orchestra seats<br/>orchestrator · reviewers · checker · worker"]
    end
    subgraph providers["AI provider layer (#34)"]
        P1["oMLX (local, default)"]
        P2["llama.cpp (OpenAI-compatible)"]
        P3["Cloud APIs (key-ref only)"]
    end
    subgraph harness["Harness layer (#35)"]
        T["Harness trait<br/>spawn · send · read · wait · ls · kill"]
        HB["herdr backend<br/>(default here)"]
        RB["rune backend<br/>(Swift port, #74)"]
    end
```

The conductor must not care whether the agent it is asking to drive lives in a
Herdr-visible terminal on this Mac or a process tob supervises **detached** (outliving the tob invocation that started it — see the ownership model, §3). The provider layer solved the
same problem for models; the harness layer solves it for the *place the driven agent runs*. Without a
single trait, every tob command would either shell out to `hc` (today) or embed rune (later), and the
moment the second backend lands the first becomes leaky by construction.

This design fixes the trait's shape, the transcript it hands back, the error taxonomy it speaks, the
two backend mappings, and how the tob command surface consumes the trait.

## 2. The Harness protocol

The trait as sketched for #35 and drawn in the architecture doc:

```text
spawn(name, task, cwd, options) -> (SessionID, TurnHandle)
send(session, text) -> TurnHandle
read(session) -> Transcript
wait(turn, timeout) -> Outcome
ls() -> [SessionRef]
kill(session)
```

### 2.1 Method surface

| Method | Question it answers | Design note |
|---|---|---|
| `spawn(name:task:cwd:options:) -> (SessionID, TurnHandle)` | "give me a place that will run `task` in `cwd`, and the handle for that launch turn" | Returns an opaque session id **plus the TurnHandle for the launch turn** (Astra delta residual A2: the initial task is itself a turn — it must have a recoverable handle and a recorded outcome like any later send, or the conductor cannot wait for a worker's first result). **Template-run backends** get the launch handle from the backend's own result (`hc run --json` → `first_message.turn`). **Backends whose launch has no turn** (a plain command run — nothing was asked of it) return a launch handle carrying the typed outcome `.no_turn`: `wait` on it returns immediately with that outcome, and the conductor uses the first real `send` for anything it wants to wait on. The id is backend-shaped but opaque here: an hc terminal address (`t7`, a name, `machine/t7`) or a rune session id. |
| `send(session:, text:) -> TurnHandle` | "submit input and give me its outcome" | **Added** in the design fix round (F4). The **herdr mapping**: `hc send <address> <text>` — text is **positional** (there is no `--text` flag, checked against installed hc 0.1.22); its result carries `turn`, `status`, `started`, `wait`, and `--wait` blocks for the settle outcome in one call. The trait's TurnHandle wraps that returned `turn` number + the session identity; it is durable (persisted in the session record) and retrying `wait` on it never resends input. Refusals: in-flight, child exited, undelivered input, missing text. |
| `read(session:) -> Transcript` | "what did it say / is it done" | Carries the structured status *and* the view the caller asked for. See §2.3. |
| `wait(turn:, timeout:) -> Outcome` | "when has this turn been answered" | Takes the **turn handle** from `send`/`spawn` (A2). The **herdr mapping** (checked against hc 0.1.22): `hc wait` has **no `--turn` option** — per-turn outcomes come from `hc send --wait` (send-and-wait in one call) or from the outcome tob itself recorded in its session record when it observed the turn (the launch turn's handle comes from `hc run --json` → `first_message.turn`; per `hc schema`, `first_message` is populated for template runs and null otherwise — a plain command run has no launch turn to wait on, which is fine: nothing was asked of it. When `first_message.sent == false`, `turn` is null and `reason` carries why — the backend records the launch as refused with that reason). The trait therefore records each turn's outcome in the session record at the time the backend observes it; **a turn no tob process waited on is `.unobserved`** — the typed outcome says so instead of guessing; `wait(turn:)` returns the **recorded outcome for that exact turn** — done / blocked / error / message — even after the terminal has advanced to later turns (that is the 1.0 gate's reconnect case: a second tob invocation asks about a past turn and gets the recorded result, not the terminal's current state). `timeout` is the conductor's own bound. The **settle** decision (quiet for `settle_ms` after output past the send echo) is distinct from the turn's **done** outcome; rune's own HLD draws that distinction and the trait preserves it (F4). |
| `ls() -> [SessionRef]` | "what is alive / what exists" | Each ref carries identity + resolved state. |
| `kill(session:)` | teardown | Idempotent; the backend decides between graceful and force paths. |

`status` is deliberately *not* a separate trait method: it is the terminal state of a `read` on a live
session and of the outcome of a `wait` on a turn. Folding it in keeps the surface at six operations —
`spawn`, `send`, `read`, `wait`, `ls`, `kill` — which is what a conductor actually drives.

### 2.2 Session identity

Three layers, matching what both backends already do:

1. **Local id** — the human-meaningful name (`--name`) or the generated `<tool>-<word>` codename
   (`rune` CODENAMES: amber, basalt, cedar, dusk, ember, flint, glade, harbor, indigo, jade, kestrel,
   larch, mesa, nimbus, onyx, pike, quartz, reef, slate, tundra, umber, vale, willow, yarrow, zephyr).
2. **Backend address** — hc: `t<n>` / name / `machine/t<n>`; rune: its own session namespace.
3. **Process identity** — pid plus OS start time, because a pid is recycled and a bare pid is not
   identity (see `Store.process_start_time` in `lib/rune/session/store.rb`).

Per-project scoping is part of identity, not an afterthought: rune scopes sessions under
`RUNE_HOME/projects/<slug>-<sha8>/sessions`, where the slug is the git working-tree basename plus a
SHA-256 prefix; two worktrees of one repo are two namespaces. hc is cwd-scoped by construction. The
trait should let the conductor namespace sessions per quest / party / match so `ls()` cannot cross
those boundaries by accident.

**Ownership model — DETACHED SUPERVISOR (adopted, A3+F5).** `tob` is a one-shot CLI, so it cannot own
an in-process supervisor that must outlive the call that spawned it. The ownership model is a
**detached supervisor** process that owns the PTY / session and serves the backend's control surface;
`spawn` launches it detached and the conductor talks to it through the backend. Teardown must verify
ownership (PID **and** start time, to survive pid recycling) before signaling. The trait carries a
**protocol version** that backends must speak; the conductor refuses to drive a backend it cannot.
A **binary-upgrade skew** is a real state: a supervisor started by an older `tob` binary may serve an
older protocol, and teardown must not assume otherwise.

### 2.3 Transcript model — raw stream vs rendered screen vs structured status

One byte stream, three views, one transcript type:

1. **Raw stream.** The ANSI-laden bytes, for debugging and bounded capture. `clean_output` (stripped)
   vs `raw_output` (raw), both bounded by `--max-output` / `--tail`, with the
   `[rune] ==== N bytes omitted by --max-output ====` marker; `--separate-streams` adds
   `clean_stdout` / `clean_stderr`. Rotation writes a `truncated` event carrying `dropped_bytes`.
   The raw stream is a backend / debugging view, not the conductor's transcript: the
   conductor-facing contract carries structured status plus the rendered screen, and raw byte
   cursors are backend-internal detail, not part of the conductor contract (F4, adopted).
2. **Rendered screen.** `--screen` runs the last 512 KB through `ScreenRenderer` at the rows/cols
   recorded in meta (default 40x120, clamp 300x1000, `screen_size_recorded` distinguishes recorded from
   fallback). Measured: a 361 KB repaint transcript rendered to a **1.1 KB screen**.
3. **Structured status.** The `Result` envelope (`status`, `data`, `error`, `exit_code`), the session
   status (`state`, `child_pid`, `supervisor_pid`, `cursor`), and the send outcome
   (`settled`, `matched`, `timed_out`, `child_exited`, `busy_at_send`, `output`, `cursor`,
   `prompt_detected`).

Design rule: the conductor decides from **structured status** (is it done? did the regex match? did the
child exit?), reads the **screen** when a human or an agent wants "what is actually on screen", and
keeps the **raw stream** for debugging and bounded capture.

**Transcripts are untrusted input** (adopted F12, harness): a raw view rendered into a human-facing or
agent-facing surface is an escape-injection path (ANSI / control sequences), so raw views must be
sanitised or escaped before being printed to a TTY.

### 2.4 Error taxonomy

Errors are structured enough that a caller branches without matching English prose (this is the
acceptance criterion of CHG-0080, which added `data.code` / `data.name` beside the prose for exactly
this reason):

- `Result.status`: `ok` | `error`.
- Exit codes: `0` ok; `126` non-executable; `127` not found; `124` timeout; `128 + signo` signal
  (interrupted); `70` supervisor crash (`EX_SOFTWARE`); `launch_failed` recorded alongside an exec
  failure (127/126); rune's own CLI exit maps to the wrapped child's exit code.
- Harness-level failures: `PTY unavailable`; `PTY allocation failed` (ENXIO/EMFILE/ENFILE/EPERM);
  session not found / not reachable / supervisor gone; malformed control request; unknown op; send
  refusals (in-flight, child exited, undelivered input, missing `text`); timeout kinds; interrupt;
  watch requires a TTY; idle timeout; stop paths.
- Every error carries a stable code and the prose, so `tob agent status` and the quest sub-runner can
  branch on code rather than string matching.

### 2.5 Protocol versioning, binary-upgrade skew and teardown (design, adopted A3+F5)

- The trait carries a **protocol version** that backends must speak; the conductor refuses to drive
  a backend whose version it cannot speak (adopted A3/F5).
- A **binary-upgrade skew** is a real, accepted state: a supervisor started by an older `tob` binary
  may serve an older protocol, and teardown must not assume otherwise (adopted A3/F5).
- **Teardown verifies PID + start time before signaling** — a bare pid is recycled, start time is not
  identity; ownership is therefore pid-plus-start-time, checked before any signal (adopted A3/F5).

## 3. Backend mapping

### 3.1 HerdrHarness — thin shell-out to `hc`

The trait is implemented by shelling out to the `hc` (Herdr Core) CLI through the existing
`HcClient` (`Shell.run(executable, arguments:) throws -> Shell.Result` in
`Sources/TobKit/Hc.swift`):

| Trait op | `hc` call |
|---|---|
| spawn | `hc run [--bg] [--name <N>] [--cwd <CWD>] [--on <M>] [--label k=v]… [--parent <P>] [--no-parent] [--no-notify] [--outlive-parent] [--rm] [--keep] [--timeout <T>] [--json] <cmd\|template> <task>` |
| send | `hc send <t> <text>` — text is **positional** (no `--text` flag in hc 0.1.22); returns `{turn, status, started, wait}`; with `--wait` it blocks for the settle outcome in the same call |
| read | `hc read <t> [--lines <N>] [--json]` — screen **and** history, rendered (line-based); not a raw byte stream with byte cursors (F4, adopted) |
| wait | `hc wait <t> [--output <X>] [--children any\|all]` — **no `--turn` option** (hc 0.1.22): it reports the terminal's *current* turn state. Per-turn outcomes for the trait come from `send --wait`, or from the outcome tob recorded in the session record when it observed that turn (see the `wait` trait row). A turn tob never waited on has the typed outcome `.unobserved` — the trait returns it rather than inventing state (Fable delta round 2) |
| interrupt | `hc interrupt <t>` — **hc-only**, not a trait op (the six-op trait covers teardown via `kill`); the conductor consumes it **through the backend**, typed as a backend-specific extension — never around the trait |
| ls | `hc ls [--all] [--label k=v]… [--json]` |
| kill | `hc kill <t>` |

Findings that shape the mapping:

- The substrate already exists: `HcClient` is a thin shell-out wrapper, so the trait's typed
  operations map onto `hc run/read/ls/kill/send/wait`. **The one measured prerequisite is fixed:**
  `Shell.run` originally waited for process exit before reading the pipes and hung at roughly
  64–70 KB of child output (Fable, measured); the shipped implementation drains both pipes
  concurrently while the child runs (`Sources/TobKit/Shell.swift`), so the bound no longer exists.
- `hc`'s CLI surface is already richer than the trait in places (`keys`, `interrupt`, `attach`,
  `put`, `exec`, `file`, `events`, `templates`, `server`, `update`, `machine`, `connect`, `schema`). The
  trait is the stable front door and deliberately does not mirror all of those; the ones the conductor
  needs are mapped (§4 notes).
- `--bg` exists precisely for the "spawn and come back" shape the trait's `spawn`/`ls`/`kill` cover;
  without it `hc run` waits like a shell, which is the synchronous shape a `wait` would answer inline.

**Prerequisite (F11, measured, adopted, and shipped):** `Shell.run` originally waited for the child
to exit before reading pipe output, hanging past roughly 64 KB of child output. The fix round
specified streaming pipe reads before exit plus a timeout; the shipped `Shell.run` drains both
pipes concurrently while the child runs, and large-transcript reads no longer hang
(today: `tob agent <name> read --lines <N>`; the raw `tob hc read` passthrough is retired).

### 3.2 Rune backends — `rune-shell` now, native embed deferred

**`rune-shell` (adopted, second backend):** implements the same trait by driving the Ruby rune
binary's CLI (checked against rune 0.9.0):

| Trait op | rune invocation |
|---|---|
| spawn | `rune session start [--name=NAME] -- <runtime argv>` (rune 0.9.0 refuses a start without `-- <command>`; the argv after `--` is the runtime, never the task; spawn runs from the seat's `cwd` — rune has no `--cwd` flag) — launches the detached supervisor owning the PTY; its control socket is **per session** (`<session_dir>/control.sock`), not a daemon |
| send | `rune session send --name=<N> -- <text>` (CLI; shell-out; rune 0.9.0 takes the name only from `--name` and joins positionals into the text, so `--` also guards a task that starts with `--`) — the reply **is** the settle outcome (rune has no separate wait verb). Speaking the control socket directly from Swift is **not adopted** pending the coexistence question (rune port doc, open questions) |
| read | `rune session read` — loads the transcript from the store (not a socket op) |
| wait | the recorded settle outcome of the send that created the turn (see the `wait` trait row — rune reports settle in the send reply) |
| ls | `rune session list` |
| kill | `rune session stop` |

**Launch turn on rune-shell:** rune has no turn numbers, and a task passed on argv at `start`
gets no settle reply. The backend therefore does not pass the task on argv: `spawn` runs
`rune session start`, then immediately issues the task as the session's **first `send`** once the readiness condition below holds — the
launch TurnHandle is that first send's settle reply. **Readiness condition:** `rune session
start` returning means the supervisor is serving its socket, not that the child agent accepts
input — hc's skill notes a send to a booting agent can be dropped — so the backend waits for the
agent's readiness marker (its first prompt/render observed on the transcript, per rune's
send-and-settle contract) before the first send. This is the path Astra's 1.0 gate runs on,
so it is specified, not assumed. Feature detection: the `rune` binary on PATH alone (socket
liveness is per-session and cannot be probed before the first spawn). This is the backend the
provider doc's fresh-Mac mapping binds (`harness = "rune-shell"`).

**`rune` (native embed, DEFERRED):** embedding the Swift port (the `RuneKit` module designed in
[`DESIGN-rune-swift-port.md`](./DESIGN-rune-swift-port.md)). Trait ops would map to ported internals:
spawn → detached supervisor process owning the PTY; read → transcript store / attach; wait →
`PendingSend` settle; ls → store + liveness; kill → stop.

This is the backend for **embedded sessions**: `tob` drives a driven agent without a human-visible
terminal in the loop. On this Mac the default is **herdr** (visible terminals are its strength; `hc` is
on PATH and tob's herdr backend already shells out to it). The rune backend is for when the conductor wants
agent-driving-agent without a visible pane.

The second backend, `rune-shell`, is specified above (adopted sequencing step 5, COUNCIL-FINDINGS);
the native Swift embed is deferred (own repo, session-core only).

### 3.3 PlainPTY (DEFERRED)

A third backend with no external process at all — a Swift PTY — for platforms where neither `hc` nor an
embedded rune is the right answer.

**DEFERRED** (adopted sequencing): PlainPTY is deferred behind the detached-supervisor ownership
model (§2.2) and the protocol-versioning work (§2.5); an in-process supervisor cannot own a session
that must outlive the one-shot CLI that spawned it, which is why the detached supervisor is the
adopted ownership model.

## 4. How tob commands consume the trait exclusively

No tob agent-facing command may import `HcClient` or the rune types directly; it speaks the protocol.

- **`tob agent status`** — asks the Harness (`ls` + `read`/`status`) whether the agent's session is
  alive and what it is doing. It must not shell out.
- **Quest subquests** — `tob quest sub q-<n> <goal> --worker <qwen|bonsai|none>` spawns a driving
  session per sub through the trait, waits its settle outcome, reads its transcript, and
  **freezes / preserves** it on block; the human decides to kill it (adopted F12, harness). The worker
  choice is an orchestrator seat, not a backend choice.
- **Parties (planned)** — spawn/kill per member, `ls` filtered by labels.
- **Future rook matches** — spawn judge + players, wait, read; `ls` to see who's alive.

The trait is what makes "the orchestrator reads a worker's screen" testable without a real terminal.

## 5. Selection: harness as a profile

Mirrors the AI provider resolution's **seat-binding model** (no env override, no global pointer):
the harness profile is bound per seat, like the provider profile (provider doc §5.1). A seat is
the noun both layers consume: agent runtime + model + provider profile + harness profile.

```text
default = "herdr"        # on this Mac
harnesses = {
  herdr = { … },          # shell-out to hc
  rune-shell = { … },     # shell-out to the Ruby rune binary (adopted second backend)
  rune = { … },           # native Swift embed — DEFERRED
}
```

- Harness selection is per seat, in the same `~/.config/tob/tob.toml` as the seat's provider
  binding; there is no environment override and no per-project selection (a cloned repo cannot
  choose which binary tob runs — supply-chain rule).
- Default **herdr** on this Mac; **rune-shell** for the no-herdr path; **rune** (native embed) deferred.
- Feature detection like the provider layer (is `hc` present? is the `rune` binary on PATH? (socket liveness is per-session — §3.2 — and cannot be probed before the first spawn) is the embedded RuneKit present?) with
  graceful skip — the same shape the provider layer uses for ComfyUI / Kokoro / oMLX orchestra presence.
- The harness profile lives in the user config (`~/.config/tob/tob.toml`); per-project harness profile
  selection from cloned repos is **forbidden** (adopted F12, harness) — a cloned repo must not be able
  to choose which binary / harness `tob` runs (supply-chain risk).

## 6. Open questions / non-goals

- Whether `wait` should take the settle knobs (`settle_ms`, `timeout_ms`, `wait_for_regex`, `no_wait`,
  `no_newline`) as trait options or as conductor-side policy. Rune already owns them; the trait may
  only forward.
- ~~Whether the harness profile lives in `~/.config/tob/tob.toml` or per-project~~ — **decided**: the harness
  profile lives in the user config (`~/.config/tob/tob.toml`); per-project harness profile selection from
  cloned repos is **forbidden** (adopted F12, harness; supply-chain risk).
- Whether `read` should take a `view` parameter (`raw` | `screen` | `status`) or always return the full
  transcript plus accessors.
- The PlainPTY backend's schedule — **DEFERRED** (adopted sequencing; §3.3).
