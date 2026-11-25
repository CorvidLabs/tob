---
kind: evidence
id: 2026-11-25-q43-real-path-quoted-title
aliases: []
claim: "built CLI against a scratch vault root: note with front matter title: \"Quoted Real\" in agents/inbox; the CLI's vault index wrote agents/index.md listing '- [Quoted Real](inbox/quoted.md)' (quotes dropped); pre-fix the same note indexed as '[\"Quoted Real\"](inbox/quoted.md)'"
result: passed
evidence_kind: product-test
revision: 3b325caf67e59bd1a11330dc1620ac60fecd9162
content: 9d8775abd271d48a62a7626981c11fb283943fc3dabadc33bd1d45d19a287364
environment: local-macos-arm64
criteria: [TOB-9]
requirements: [REQ-vault-12]
contracts: []
limitations: []
observed: 2026-11-25T21:09:50Z
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
**built CLI against a scratch vault root: note with front matter title: "Quoted Real" in agents/inbox; the CLI's vault index wrote agents/index.md listing '- [Quoted Real](inbox/quoted.md)' (quotes dropped); pre-fix the same note indexed as '["Quoted Real"](inbox/quoted.md)'.**

Recorded as passed in local-macos-arm64 at revision 3b325caf67e5, observed 2026-11-25T21:09:50Z.
