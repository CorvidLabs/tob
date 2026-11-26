---
change: tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing
artifact: requirements
---

# Requirements

R1 (missing root): `tob doctor` SHALL fail fast when the project root does
not exist: exit 1 with a plain one-line message naming the missing root,
before any child process is launched. The default root (the CorvidLabs
chough project) is checked the same way.

R2 (unavailable binary): when the `chough` or `specsync` binary cannot be
launched (missing or not executable), doctor SHALL keep the existing
`(chough unavailable: …)` / `(specsync unavailable: …)` annotation, record a
failure per missing binary, print its `✗` line like any other failure, and
exit 1 instead of completing with `═══ doctor complete ═══`.

R3 (no change elsewhere): a root that exists with both binaries launchable
keeps today's report and exit codes — 0 when both children succeed (and the
final `═══ doctor complete ═══` is printed), 1 when a child reports failure.
