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

Fake command script (the fake object): a `.cjs` file that
1. spawns a grandchild (`process.execPath -e "setInterval(()=>{},1000)"`,
   plain spawn → the grandchild stays in the command's process group),
2. prints `PIDS <process.pid> <grandchild.pid>` to stdout,
3. idles forever.

- **Abort kills the group (T2):** run `streamCommand(node, [script],
  { onLine, signal, timeout: 30_000 })`; wait for the PIDS line;
  `controller.abort()`; await the result → `killed === true`. Poll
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
