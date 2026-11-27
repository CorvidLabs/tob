# Lesson bundle: pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Pi /image cancels the whole spawned process group on Esc and on timeout, so every descendant of the generation stops
- **Kind**: Feature
- **Specs**: pi
- **Paths**: pi-extensions/<redacted:host-name>.ts, pi-extensions/<redacted:host-name>.test.ts
- **Acceptance**: On Esc (the abort signal) or the 20-minute timeout, the /image extension signals the whole process group of the spawned 'tob image generate' — not just the direct child — so every descendant (the Python generation child, any nested helper subprocess) stops and the GPU work stops with it. The command resolves with the killed flag (timeout: code 124) and the UI still notifies 'Image cancelled'; a child that exits 0 on its own is unchanged (no signal sent, code 0, killed false); if the group is already gone (ESRCH) the kill falls back to the single child instead of throwing; on platforms where group signalling is unavailable the single-child kill keeps working. The extension test (node --test) spawns a fake command whose own child keeps running, fires abort and separately the timeout, and asserts both the direct child and its grandchild are dead, plus a normal-exit case that sends no signal.

## Evidence

- Verification commit: `ee9481884fa78fb5e443592cbca68791bee0a08d`
- Base commit: `4f2dfd76e7467ee80cf91269dd49c39b3c554d4c`
- Verified by: `specsync check --spec pi`

## From the change's context.md

# Context

Quest q-3 ("Cancelling an image stops the work: Pi Esc, SIGTERM to tob, and
--timeout"), subquest q-3-3. Today `streamCommand` in `pi-extensions/tob.ts`
(the `/image` extension's runner, around line 831) spawns the
`tob image generate` binary with plain `spawn` — the child stays in the
extension's process group — and both cancel paths, the timeout
(`child.kill("SIGTERM")` at line 859) and the Esc/abort handler
(`child.kill("SIGTERM")` at line 862), signal **only the direct child**.
Everything the command itself spawned — the Python diffusers child (the
main GPU worker) or `image 3d`'s restyle helper subprocess — is not signalled
by the extension at all. With q-3-1's forwarding in place the direct
SIGTERM reaches the Python child, and q-3-2 stops the ComfyUI job; this
subquest is the defence-in-depth layer the quest title asks for: the
extension kills the **whole process group**, so any descendant of the
generation — today's or a future one — dies with the cancel, even if a
middleware layer forwards nothing.

Constraints: TOB-2 (stable non-interactive output), TOB-3 (the `/image`
contract in REQ-pi-4: args, picker, the 20-minute timeout, the saved-line
handling — all unchanged), TOB-9 (the extension test in
`pi-extensions/tob.test.ts`, run by `fledge run test-pi` = `node --test`).

The `pi` spec owns both files (`pi-extensions/tob.ts`,
`pi-extensions/tob.test.ts`); the change therefore declares the `pi` spec
(the task template's `--spec core` does not own them — the ownership check
would refuse). The affected-path entries use the redacted form required by
the chough leak guard on this Mac (host name equals the extension file
names' stem; known open chough bug; Leif's option-1 ruling, commit
9a033d4): the real paths are `pi-extensions/tob.ts` and
`pi-extensions/tob.test.ts`.

Subquests q-3-1 and q-3-2 are defined in their own changes and gates
(first in this quest); they are independent of this one — the group kill
works regardless of whether the child forwards.

## From the change's testing.md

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

## Where these lessons go

- `specs/pi/context.md`
