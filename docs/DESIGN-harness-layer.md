# Design: the Swift Harness trait for tob

- **Status:** design only — quest **q-13**, subquest **q-13-1** (tob issue **#35**); task prepared, no
  product code in this change.
- **Companion:** [`DESIGN-rune-swift-port.md`](./DESIGN-rune-swift-port.md) — the rune side of the
  second backend named here.
- **Alignment source:** [`tob/docs/ARCHITECTURE.md`](../../_tob/docs/ARCHITECTURE.md) at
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
        P2["Ollama / llama.cpp"]
        P3["Cloud APIs (key-ref only)"]
    end
    subgraph harness["Harness layer (#35)"]
        T["Harness trait<br/>spawn · read · wait · ls · kill"]
        HB["herdr backend<br/>(default here)"]
        RB["rune backend<br/>(Swift port, embedded)"]
    end
```

The conductor must not care whether the agent it is asking to drive lives in a
Herdr-visible terminal on this Mac or inside the same process as `tob`. The provider layer solved the
same problem for models; the harness layer solves it for the *place the driven agent runs*. Without a
single trait, every tob command would either shell out to `hc` (today) or embed rune (later), and the
moment the second backend lands the first becomes leaky by construction.

This design fixes the trait's shape, the transcript it hands back, the error taxonomy it speaks, the
two backend mappings, and how the tob command surface consumes the trait.

## 2. The Harness protocol

The trait as sketched for #35 and drawn in the architecture doc:

```text
spawn(name, task, cwd, options) -> SessionID
read(session) -> Transcript/status
wait(session, timeout) -> Outcome
ls() -> [SessionRef]
kill(session)
```

### 2.1 Method surface

| Method | Question it answers | Design note |
|---|---|---|
| `spawn(name:task:cwd:options:) -> SessionID` | "give me a place that will run `task` in `cwd`" | Returns an opaque session id the conductor can hold, pass to `read`/`wait`/`kill`, and put in `ls`. The id is backend-shaped but opaque here: an hc terminal address (`t7`, a name, `machine/t7`) or a rune session id. |
| `read(session:) -> Transcript` | "what did it say / is it done" | Carries the structured status *and* the view the caller asked for. See §2.3. |
| `wait(session:, timeout:) -> Outcome` | "when has this turn been answered" | Carries the settle outcome; `timeout` is the conductor's own bound (rune already bounds via `--settle-ms` / `--timeout-ms`). |
| `ls() -> [SessionRef]` | "what is alive / what exists" | Each ref carries identity + resolved state. |
| `kill(session:)` | teardown | Idempotent; the backend decides between graceful and force paths. |

`status` is deliberately *not* a separate trait method: it is the terminal state of a `read` on a live
session and of the outcome of a `wait`. Folding it in keeps the surface at five operations, which is
what a conductor actually drives.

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

### 2.3 Transcript model — raw stream vs rendered screen vs structured status

One byte stream, three views, one transcript type:

1. **Raw stream.** The ANSI-laden bytes. `clean_output` (stripped) vs `raw_output` (raw), both bounded
   by `--max-output` / `--tail`, with the `[rune] ==== N bytes omitted by --max-output ====` marker;
   `--separate-streams` adds `clean_stdout` / `clean_stderr`. Cursors are absolute byte offsets with
   per-gap accounting; rotation writes a `truncated` event carrying `dropped_bytes`.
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

## 3. Backend mapping

### 3.1 HerdrHarness — thin shell-out to `hc`

The trait is implemented by shelling out to the `hc` (Herdr Core) CLI through the existing
`HcClient` (`Shell.run(executable, arguments:) throws -> Shell.Result` in
`Sources/TobKit/Hc.swift`):

| Trait op | `hc` call |
|---|---|
| spawn | `hc run [--bg] [--name <N>] [--cwd <CWD>] [--on <M>] [--label k=v]… [--parent <P>] [--no-parent] [--no-notify] [--outlive-parent] [--rm] [--keep] [--timeout <T>] [--json] <cmd\|template> <task>` |
| read | `hc read <t> [--lines <N>] [--json]` |
| wait | `hc wait <t> [--output <X>] [--children]` |
| ls | `hc ls [--all] [--label k=v]… [--json]` |
| kill | `hc kill <t>` |

Findings that shape the mapping:

- The substrate already exists: `HcClient` is a thin shell-out wrapper, so the trait's "shell-out to
  `hc run/read/ls/kill`" is mostly typed-operation mapping on top of it, not new plumbing.
- `hc`'s CLI surface is already richer than the trait in places (`send`, `keys`, `interrupt`, `attach`,
  `put`, `exec`, `file`, `events`, `templates`, `server`, `update`, `machine`, `connect`, `schema`). The
  trait is the stable front door and deliberately does not mirror all of those; the ones the conductor
  needs are mapped (§4 notes).
- `--bg` exists precisely for the "spawn and come back" shape the trait's `spawn`/`ls`/`kill` cover;
  without it `hc run` waits like a shell, which is the synchronous shape a `wait` would answer inline.

### 3.2 RuneHarness — native embed of the Swift rune port

The second backend implements the same trait by embedding the Swift port of rune (the `RuneKit` module
designed in [`DESIGN-rune-swift-port.md`](./DESIGN-rune-swift-port.md)). Trait ops map to ported
internals: spawn → in-process supervisor/PTY; read → transcript store / attach; wait → `PendingSend`
settle; ls → store + liveness; kill → stop.

This is the backend for **embedded sessions**: `tob` drives a driven agent without a human-visible
terminal in the loop. On this Mac the default is **herdr** (visible terminals are its strength; `hc` is
on PATH and `tob hc …` already forwards). The rune backend is for when the conductor wants
agent-driving-agent without a visible pane.

### 3.3 PlainPTY (later)

A third backend with no external process at all — a Swift PTY — for platforms where neither `hc` nor an
embedded rune is the right answer.

## 4. How tob commands consume the trait exclusively

No tob agent-facing command may import `HcClient` or the rune types directly; it speaks the protocol.

- **`tob agent status`** — asks the Harness (`ls` + `read`/`status`) whether the agent's session is
  alive and what it is doing. It must not shell out.
- **Quest subquests** — `tob quest sub q-<n> <goal> --worker <qwen|flint|none>` spawns a driving
  session per sub through the trait, waits its settle outcome, reads its transcript, kills it on
  block. The worker choice is an orchestrator seat, not a backend choice.
- **Parties (planned)** — spawn/kill per member, `ls` filtered by labels.
- **Future rook matches** — spawn judge + players, wait, read; `ls` to see who's alive.

The trait is what makes "the orchestrator reads a worker's screen" testable without a real terminal.

## 5. Selection: harness as a profile

Mirrors the AI provider selection (profile > env > default):

```text
default = "herdr"        # on this Mac
harnesses = {
  herdr = { … },
  rune = { … },          # embedded sessions
}
```

- Explicit choice (per command / config) > environment > default.
- Default **herdr** on this Mac; **rune** for embedded sessions.
- Feature detection like the provider layer (is `hc` present? is the embedded RuneKit present?) with
  graceful skip — the same shape the provider layer uses for ComfyUI / Kokoro / oMLX orchestra presence.

## 6. Open questions / non-goals

- Whether `wait` should take the settle knobs (`settle_ms`, `timeout_ms`, `wait_for_regex`, `no_wait`,
  `no_newline`) as trait options or as conductor-side policy. Rune already owns them; the trait may
  only forward.
- Whether the harness profile lives in `~/.config/tob/` or per-project.
- Whether `read` should take a `view` parameter (`raw` | `screen` | `status`) or always return the full
  transcript plus accessors.
- The PlainPTY backend's schedule.
