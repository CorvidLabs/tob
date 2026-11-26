---
change: tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing
artifact: context
---

# Context

`tob doctor` (`Doctor.run()` in `Sources/tob/Tob.swift`, catch branches at
:119-121 and :136-138) annotates a missing binary or a child that cannot be
launched — `(chough unavailable: …)` / `(specsync unavailable: …)` — and then
prints `═══ doctor complete ═══` and exits 0. A broken toolchain therefore
looks healthy to the agent that runs doctor to check it (TOB-6 violation:
"nothing fails silently", and TOB-2 for shell agents).

Missing root: with `-r <no-such-dir>` the children are launched with
`currentDirectory` set to a path that does not exist, `process.run()` throws,
and the same catch-and-exit-0 path swallows it.

The success/child-failure exit behaviour already works: any child-reported
failure lands in `failures` and the report exits 1. Only the two
unavailable-catches and the missing-root case are unreported.

REQ-core-5 documents the old behaviour ("the report still completes") and
also claims the command "exits 0 when a child reports failure (current
behaviour)" — the second sentence is stale against the code, which already
exits 1 on child failure via the `failures` list. The delta rewrites
REQ-core-5 to match the intended behaviour and drops the stale sentence.

Record note: `affected_paths` stores the CLI source file redacted
(`<redacted:path>Sources/<redacted:host-name>/<redacted:host-name>.swift`);
the real path is `Sources/tob/Tob.swift` (host-name collision,
seats-harness option-1 precedent).
