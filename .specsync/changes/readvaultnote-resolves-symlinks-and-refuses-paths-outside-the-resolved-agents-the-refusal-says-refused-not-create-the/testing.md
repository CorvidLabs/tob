---
change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
artifact: testing
---

# Testing

Unit tests (TobFailuresTests, real temp filesystem, real symlinks):

1. Present note: `agents/inbox/<note>.md` and `inbox/<note>.md` both
   return the contents (old inputs, old behaviour — the test must still
   pass for the old input).
2. Missing note inside `agents/`: `missing` result.
3. `people/` component: `refused` (was nil before; same behaviour, typed
   now).
4. New — escaping symlink: a note path inside `agents/inbox/` that is a
   symlink to a file outside the vault root (e.g. under `people/`):
   `refused`, and the target's contents are never read.
5. New — symlinked parent folder: `agents/inbox` itself a symlink out of
   the root: `refused`.
6. Dangling symlink: target absent — inside the root: `missing`; outside
   the root: `refused`. (Resolution uses the longest existing prefix.)

Real path (TOB-9): after the build, set `TOB_VAULT` to a scratch vault,
create an escaping symlink under `agents/inbox/`, run the built binary's
vault read subcommand, and observe: exit 1, a refusal line (contains
"refused"), no note contents, no create-the-note hint; then run the same
subcommand on a missing note and observe the create-the-note next action
still there.

Repository checks: `fledge run fmt`, `fledge run test`, `fledge run lint`
must pass; `swift build && swift test` stays green after every code edit.

A Chough case for the refusal exists in the module's case file; running or
recording it belongs to the session's test stage (plain text in tasks.md,
not a checkbox, so `change check` is not blocked).
