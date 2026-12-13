---
change: the-morning-sweep-emits-a-process-lessons-in-force-block-in-the-morning-facts-from-open-process-classification-bugs-and
artifact: context
---

# Context

# Context

q-20 completes criterion TOB-20 (Leif, 2026-12-12: compounding knowledge; approved
with "Yes, I want you to do that"). The prior capture under session
2026-12-12-tob20-morning-lessons was stranded when that session stalled. The daemon
already runs the morning-facts job (Sources/TobKit/Daemon.swift; the q-9/q-10 run
history work lives there too). Records to read: .chough/bugs/*.md front matter
(status: open, classification: process) and knowledge/journal/*.md front matter
(kind: learned, dated). Constraints: rule not story, leak-guard rules apply
(no local paths/users/hosts), absent inputs = absent block, lenient parsing.

## Review round (2026-12-13, qwen4 primary reviewer seat — B1/M1 resolution)

**B1 — the block now has a real entry point.** `tob morning-lessons`
(Sources/tob/Commands/MorningLessons.swift, registered in
Sources/tob/Tob.swift, declared in specs/core/core.spec.md's files list)
prints `MorningLessons.block` for the tob workspace (`TOB_WORKSPACE`, else
`~/Development/_tob`): plain text, exit 0; absent or empty inputs print
nothing and exit 0 — the honest-empty contract. This is the surface the
morning-facts seat's task calls; the daemon stays untouched (REQ-daemon-1).
The delta's mechanism-agnostic wording ("the morning sweep SHALL emit"; AC1
"the morning-facts output gains") matches the wired system as written, so the
AC1 text was not amended: it names the behavior, not the mechanism, and the
change is canonicalized.

**M1 — the bug half is inert against this repo's data (honest limitation, no
code change).** chough's current bug classification vocabulary (unclassified,
product-defect, regression, environment, requirement-gap, evidence-gap) carries
no `process` value, and no bug in this repo has `classification: process`. The
collector implements the approved delta exactly as written (exact match on
`status: open` + `classification: process`), so bug lines appear the moment a
bug is recorded with that classification; until then the bug half yields zero
lines on real data. This is a repo-data/vocabulary fact, not a code defect. The
journal half is live: the real binary over this repo's records yields a
two-line block (2026-12-06, 2026-12-12 posts), verified 2026-12-13.
