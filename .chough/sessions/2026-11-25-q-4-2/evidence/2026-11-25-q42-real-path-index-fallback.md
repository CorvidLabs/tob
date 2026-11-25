---
kind: evidence
id: 2026-11-25-q42-real-path-index-fallback
aliases: []
claim: "built CLI against a scratch vault root: untitled note 'My Note.md' in agents/inbox; the CLI's vault index wrote agents/index.md listing '- [My Note](inbox/My Note.md)' (extension dropped, not one character); pre-fix the same run listed '[My Note.m](inbox/My Note.md)' (caught on the first run with the stale binary, re-verified after rebuild)"
result: passed
evidence_kind: product-test
revision: bc5e6e09f24279aece9a9e12cc9d2f92abbf844e
content: 076138de37449280fccec5ced3dc2646fa3b3818a5fe6e81769c71456e9eac82
environment: local-macos-arm64
criteria: [TOB-9]
requirements: [REQ-vault-12]
contracts: []
limitations: []
observed: 2026-11-25T21:03:30Z
actor:
  - agent: pi-t194
    model: Qwen3.8-27B-oQ6e-mtp
    terminal: t194
---
**built CLI against a scratch vault root: untitled note 'My Note.md' in agents/inbox; the CLI's vault index wrote agents/index.md listing '- [My Note](inbox/My Note.md)' (extension dropped, not one character); pre-fix the same run listed '[My Note.m](inbox/My Note.md)' (caught on the first run with the stale binary, re-verified after rebuild).**

Recorded as passed in local-macos-arm64 at revision bc5e6e09f242, observed 2026-11-25T21:03:30Z.
