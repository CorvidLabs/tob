---
change: "fix-ci-req-canonical-1"
date: 2026-11-27
---

Fix-ci-req-canonical-1

Erratum 2026-11-27 (t14z): the materialization of this change's REMOVED delta
matched by requirement id and removed the wrong same-id block (the canonical
text after archive held the unapproved paraphrase, not the two-phase contract).
Caught by corvid-agent's #54 review; corrected by hand post-archive — the
canonical REQ-ci-1 body now byte-matches the archived ci-two-phase-1 delta
(heading level and one trailing blank line aside). Upstream candidate: same-id
REMOVED deltas are ambiguous; the checker cannot tell which block was deleted.
