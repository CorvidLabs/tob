---
change: persistent-rune-workers-owned-by-the-tob-daemon-the-daemon-owns-rune-sessions-that-survive-the-tob-process-and-auto
artifact: plan
---

# Plan

## Approach

Order matters: the template-body gap changes how every rune launch works, so
it lands first; persistence builds on it; the unified view consumes both.

1. **Template body on rune launch** — `RuneHarness`/`AgentCommandHarness`
   currently resolve only the template's runtime argv. Load the template body
   the way herdr's dispatch does (installed templates home first
   `~/.config/herdr-core/templates/`, repo mirror `herdr-templates/` fallback,
   plain error if neither) and deliver it as the first message, followed by the
   task. Test: a fake runtime captures stdin; assert body-then-task ordering.
2. **Daemon-owned rune sessions** — extend `DaemonRuneSessions`
   (`<state-dir>/daemon-rune.sock`) so `tob daemon rune spawn` returns a
   handle, the daemon keeps the `RuneSession` alive across caller exit, and
   `tob daemon rune read|status|stop <session>` work on the daemon side.
3. **Idempotent daemon auto-start** — commands that need the daemon probe the
   socket and start `tob daemon run` transparently when absent; a second start
   is a no-op that exits 0.
4. **Unified `tob agent status`** — merge herdr rows (existing `hc ls`
   sampling) with daemon rune rows into one party table: name, backend, state,
   tok/s. Tok/s via `PiSessionUsageSampler` for both backends; a session with
   no rate yet prints a missing marker, never a guess.

## Out of scope

- The party watch TUI (ticket C, separately scoped).
- Any seat default flip or edit to `~/.config/tob/tob.toml`.
- Bench 2 (median of 3; it consumes this change, it does not belong in it).
- Removing `hc` from `HerdrHarness`; any change to herdr's dispatch behavior.
- Repository visibility, the menu bar, PR #99.

## Steps

1. Read RuneHarness, AgentCommandHarness, DaemonRuneSessions, the daemon
   entry point, and the current `tob agent status` implementation; write
   failing tests for T1 (body-then-task) first.
2. Implement T1 template-body delivery + test green.
3. Implement T2 daemon-owned session lifecycle (spawn/status/read/stop over
   the socket, daemon holds the session) + lifecycle tests with a fake runtime.
4. Implement T3 idempotent auto-start + start-twice test.
5. Implement T4 unified status aggregation + fake-backend tests; wire the CLI.
6. Update specs (REQ-core-54 delta applied), README/docs, testing.md evidence;
   full `swift test` green; specsync change check.

## Risks

- The daemon currently hardcodes HerdrHarness jobs; the rune-session path
  must not disturb the herdr job path — contained by keeping the socket
  methods separate and testing both.
- Template-body delivery could double-deliver when the template is absent
  (body nil): the launch must degrade to task-only exactly as today.
- Daemon auto-start could spawn duplicate daemons under a race; guard with
  the existing socket probe plus a lockfile/pid check, tested with two
  concurrent ensure calls.
- Auto-start on a command that never needed the daemon before changes CLI
  behavior; only status/spawn paths auto-start, nothing else.

## Constraints consulted

- Lesson: test the real path — the unified status must aggregate through the
  same code the CLI calls, not a private side channel.
- TOB-2/TOB-8: drive through tob's own commands; TOB-4: no secrets.
- Leif's decisions: Herdr Core first-class (hc untouched); daemon auto-start
  on demand; workers via rune-dispatched deepseek seats.
- Hard lesson: never start long-running processes inside `$( … )`.