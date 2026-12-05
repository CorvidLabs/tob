---
change: fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams
artifact: testing
---

# Testing

- `swift test` full suite — 0 failures (new tests: agent unknown-verb refusal
  includes party; AgentSampler default resolves hcBinary).
- `specsync check` — consistent with the committed tree.
- Doc claims verified against the binary: `tob council party --help`,
  `tob vault sync --help`, `tob agent <seat> status --json` exit 0,
  `tob providers list`, `tob ledger --help`, `tob env`.
