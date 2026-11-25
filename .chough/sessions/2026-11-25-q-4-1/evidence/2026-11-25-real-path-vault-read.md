---
kind: evidence
id: 2026-11-25-real-path-vault-read
aliases: []
claim: "built CLI run against a scratch vault root via the environment override (evidence for REQ-core-28 as well; the flag only accepts companion requirements): regular note prints contents (exit 0); escaping symlink under agents/inbox prints 'note read failed ... next action: refused — the path resolves outside the agent vault's agents/ directory (agent notes only)' (exit 1, no contents, no create-the-note hint); missing note keeps the create-the-note next action (exit 1)"
result: passed
evidence_kind: product-test
revision: 4dcd89a338950553767f8df826b32cf94db3dbee
content: 166257e6e20e6b24a84ddcbfbeeff21e43dc1bb0bba498470a5f333f067f6f89
environment: local-macos-arm64
criteria: [TOB-2, TOB-6]
requirements: [REQ-vault-5]
contracts: []
limitations: []
observed: 2026-11-25T20:39:47Z
actor:
  - terminal: t194
---
**built CLI run against a scratch vault root via the environment override (evidence for REQ-core-28 as well; the flag only accepts companion requirements): regular note prints contents (exit 0); escaping symlink under agents/inbox prints 'note read failed ... next action: refused — the path resolves outside the agent vault's agents/ directory (agent notes only)' (exit 1, no contents, no create-the-note hint); missing note keeps the create-the-note next action (exit 1).**

Recorded as passed in local-macos-arm64 at revision 4dcd89a33895, observed 2026-11-25T20:39:47Z.
