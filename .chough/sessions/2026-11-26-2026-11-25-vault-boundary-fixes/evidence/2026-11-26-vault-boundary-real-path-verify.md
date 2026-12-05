---
kind: evidence
id: 2026-11-26-vault-boundary-real-path-verify
aliases: []
claim: "built CLI against a scratch vault root (planted agents/inbox/x.md -> ../../people/leif/n.md plus a regular titled note): vault index writes an index whose inbox section lists only '- [Regular Agent Note](inbox/regular.md)' — the outside title is absent (baseline before the fix listed '- [Leif Human Note](inbox/x.md)'); vault read inbox/x.md exits 1 with the refusal line (agent notes only), no contents. Read TOCTOU re-check pinned at unit level: dangling escaping symlink reports missing, and once the outside target exists the read is refused, never contents."
result: passed
evidence_kind: product-test
revision: 097ec0c7ff6cbb6012a5c3aaf395175dd0e54872
content: af88582e9e55e8b8e778ed6b910cde363a37170149f9e13174d515e09c6aeaad
environment: local-macos-arm64
criteria: [TOB-6, TOB-9]
requirements: [REQ-vault-12, REQ-core-28]
contracts: []
limitations: []
observed: 2026-11-26T03:24:40Z
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
**built CLI against a scratch vault root (planted agents/inbox/x.md -> ../../people/leif/n.md plus a regular titled note): vault index writes an index whose inbox section lists only '- [Regular Agent Note](inbox/regular.md)' — the outside title is absent (baseline before the fix listed '- [Leif Human Note](inbox/x.md)'); vault read inbox/x.md exits 1 with the refusal line (agent notes only), no contents. Read TOCTOU re-check pinned at unit level: dangling escaping symlink reports missing, and once the outside target exists the read is refused, never contents.**

Recorded as passed in local-macos-arm64 at revision 097ec0c7ff6c, observed 2026-11-26T03:24:40Z.
