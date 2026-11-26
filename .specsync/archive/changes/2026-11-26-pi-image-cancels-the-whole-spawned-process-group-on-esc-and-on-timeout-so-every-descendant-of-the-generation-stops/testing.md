---
change: pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops
artifact: testing
---

# Testing

All in `pi-extensions/tob.test.ts` (node:test, run by `fledge run
test-pi` = `node --test pi-extensions/tob.test.ts`), driving the real
exported `streamCommand` — the function the `/image` handler really calls
in its default branch — with fake command scripts (temp files, created in
the test, removed in `after`/`finally`). No mock servers.

Fake command script (the fake object): a temp `sh` script that
1. spawns an idling grandchild (`sh -c '…; while :; do sleep 60 & wait; done' &`
   — plain spawn, so the grandchild stays in the command's process group),
2. writes both pids to a file the test passes as `$1`
   (`echo "$$ $!" > "$1"`),
3. idles forever.

The pids go to a file, not stdout: `streamCommand` filters every output
line through `imageStatusLine` before `onLine` sees it, so a foreign
`PIDS` line could never arrive (implementation note — the plan's
stdout-line design was replaced at T2, assertions unchanged).

- **Abort kills the group (T2):** run `streamCommand(script, [pidFile],
  { onLine, signal, timeout: 60_000 })`; poll the pid file until it
  carries two live pids; `controller.abort()`; await the result →
  `killed === true`. Poll
  `process.kill(pid, 0)` for the child pid and the grandchild pid until
  both throw ESRCH (5 s deadline, fail with the pids if not). This is the
  regression the quest exists for: the grandchild dies without the
  command having forwarded anything itself.
- **Timeout kills the group (T3):** same script, `timeout: 1_500`, no
  abort → resolves with code 124, `killed === true`; both pids poll to
  ESRCH.
- **Old input (T4a):** a script that prints `done` and exits 0 → code 0,
  `killed === false`; the stdout line still arrives via `onLine`.
- **Late abort (T4b):** the exit-0 script; after the promise resolves,
  `controller.abort()` → no exception escapes the kill path (ESRCH
  fallback), the resolved result is unchanged.
- **Full gate (T5):** `fledge run test-pi` green; `swift build && swift
  test` green (no Swift files are touched by this change; run per the
  quest's standing gate).

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-pi-8 | `node --test pi-extensions/tob.test.ts` 40/0 (36 pre-existing + 4 new, all driving the real `streamCommand` the `/image` handler calls, with fake command scripts — no harness): `streamCommand abort kills the whole process group, not just the direct child` (the fake command spawns an idling grandchild and reports both pids to a file; both are alive before `controller.abort()`; the result resolves with `killed === true`; both pids poll to ESRCH within 5 s — the grandchild dies although nothing was forwarded to it individually); `streamCommand timeout kills the whole process group and resolves with code 124` (same script, `timeout: 1500`, no abort → `code === 124`, `killed === true`, both pids dead); `streamCommand lets a child that exits 0 on its own finish unchanged (no signal)` (prints a line, `code === 0`, `killed === false`, the stdout line still arrives via `onLine`); `streamCommand abort after the child already exited does not throw (ESRCH fallback)` (abort after resolve → the kill path swallows the gone group, resolved result unchanged). The group kill itself is `detached: true` on POSIX so the child leads its own process group, and `killGroup` signals `process.kill(-child.pid, "SIGTERM")` with a fallback to the single child when the group is already gone (ESRCH) or on non-POSIX platforms. `swift build && swift test` green with no Swift files touched, per the quest's standing gate. Live acceptance with a real Pi `/image` Esc is the ship-time step, recorded there then. |

Live acceptance (quest-level, at ship time, recorded in the quest/session
records): in a real Pi session, `/image a cat --model sdxl` (diffusers),
Esc within the first minute → the `tob` process and its Python child
(disappear from `ps`) stop together, the card notifies "Image cancelled",
and the GPU goes quiet; repeat with `--backend comfyui` together with the
q-3-2 acceptance (the ComfyUI job is interrupted).
