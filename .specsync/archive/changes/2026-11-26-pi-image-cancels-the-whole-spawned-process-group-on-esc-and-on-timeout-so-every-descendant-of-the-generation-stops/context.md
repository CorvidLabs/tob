---
change: pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops
artifact: context
---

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
