---
change: pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops
artifact: plan
---

# Plan

## Approach

`streamCommand` in `pi-extensions/tob.ts` (the function the `/image`
handler really calls in its default branch — `runner ? await runner(...)
: await streamCommand(TOB, execArgs, { onLine: paint, signal:
abort.signal, timeout: IMAGE_TIMEOUT_MS })`):

```ts
const isPosix = process.platform !== "win32"
const child = spawn(command, args, {
  stdio: ["ignore", "pipe", "pipe"],
  // POSIX: the child leads its own process group, so a cancel can signal
  // the whole tree — the child and everything it spawned (the Python
  // generation process, nested helpers) — in one shot.
  detached: isPosix,
})

const killGroup = (signal: NodeJS.Signals) => {
  if (!isPosix) { try { child.kill(signal) } catch { /* already exited */ } return }
  try {
    process.kill(-child.pid!, signal) // the whole process group
  } catch (err) {
    // group already gone (ESRCH) — or an unexpected platform refusal:
    // fall back to the direct child and never throw out of the kill path
    try { child.kill(signal) } catch { /* already exited */ }
  }
}

const timer = setTimeout(() => { killGroup("SIGTERM"); finish(124, true) }, opts.timeout)
const onAbort = () => killGroup("SIGTERM")
```

Everything else in `streamCommand` (line streaming, `imageStatusLine`,
`close`/`error` handling, the `finish` guard) is unchanged. The export is
added beside the other test-facing exports (`export function
streamCommand`), matching the file's existing pattern.

## Out of scope

- The `pi.exec` call sites (`/tob` passthrough, `image list-models`,
  `voice`, `open`): those run through Pi's own exec with its own timeout;
  the quest names only the `/image` generation spawn.
- SIGKILL escalation after a grace period: SIGTERM to the group is the
  quest's contract; a SIGKILL sweep is a follow-up if a stubborn
  descendant is ever observed.
- Windows group semantics (job objects): out of scope; R2's plain
  single-child fallback keeps today's behaviour there.
- The `docs/AGENTS.md` extension bullet (no docs file in the declared
  path set) — noted in docs.md as a follow-up.

## Steps

1. `streamCommand`: `detached` on POSIX + `killGroup` at the timeout and
   abort sites; export the function.
2. Extension test in `pi-extensions/tob.test.ts`:
   - temp fake command script: spawns a grandchild that idles forever,
     reports both pids, idles. (At T2 the report became a pid file —
     `echo "$$ $!" > "$1"` — because `streamCommand` filters every stdout
     line through `imageStatusLine`, so a `PIDS` line could never reach
     `onLine`; the assertions are unchanged. See testing.md.)
   - abort case: wait for the pids, `controller.abort()`, await the
     result (`killed === true`), then poll `process.kill(pid, 0)` for both
     pids until ESRCH (5 s deadline).
   - timeout case: same script, `timeout: 1500`, no abort → code 124,
     `killed === true`, both pids dead.
   - normal case: a script that prints a line and exits 0 → code 0,
     `killed === false`.
   - late-abort case: the script exits 0 first; abort afterwards → no
     throw out of the kill path.
3. `fledge run test-pi` green; `swift build && swift test` unaffected
   (no Swift files touched) but run anyway per the quest's gate.

## Risks

- **Detached spawn changes nothing observable on success:** stdio is
  explicit pipes, no TTY inheritance; `close` still resolves the promise.
  Verified by the normal-case test.
- **Zombie/reaping:** the extension (node) is the parent, so the group
  leader is reaped on `close` as today; the grandchild is reaped by its
  parent (the group leader). No new leak.
- **Group gone before the kill:** the ESRCH fallback covers the
  already-exited case (the late-abort test pins it); a kill that lands
  between "child exited" and "group reaped" just reaps what is left of
  the group, which is ours alone.
- **Pi running the extension on non-macOS:** R2 keeps single-child
  behaviour; this Mac is the deployment target (TOB-3's scope).

## Constraints consulted

- TOB-3 / REQ-pi-4: the `/image` contract (args, timeout, notifies) is
  preserved byte for byte; only what the cancel does to the process tree
  changes.
- TOB-9 + house rule: the test drives the real `streamCommand` (the
  function the handler really calls) with a fake command script — the
  fake object in the test, no RPC or mock-server harness, no server
  started inside a substitution.
- Chough leak guard (REQ-records-006): the two affected-path entries use
  the redacted form (Leif's option-1 ruling, 9a033d4).
