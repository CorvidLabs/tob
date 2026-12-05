---
change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
artifact: design
---

# Design

No design surface beyond the delta: docs edits restore descriptions to what
the code already does; code edits are a refusal-list entry (Agent.run's
unknown-verb handling), a printed-roster refresh in the env guide (the
REQ-core-2 delta), and default-initialiser resolution through the existing
TobKit.hcBinary helper. No new modules, no protocol changes, no persisted
data.
