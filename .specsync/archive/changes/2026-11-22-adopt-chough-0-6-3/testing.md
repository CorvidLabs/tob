---
change: adopt-chough-0-6-3
artifact: testing
---

# Testing

This change alters records and tooling only, so verification is structural:

- `specsync check` — all 7 module specs must pass (observed: 7 passed, 0 failed,
  file coverage 11/11, LOC coverage 3334/3334, on commit dffd25e).
- `specsync change check adopt-chough-0-6-3 --commit` — the change's own gate.
- `chough skill status` — the installed bundle must be current for openai and claude.
- `chough next` / `chough status` — must read native state without refusal.
- `chough doctor` — no debt that blocks a fresh worktree from entering Chough.

No product test suites are affected; `swift build`, `swift test` (26/26) and
`fledge run test-pi` (30/30) were run by the test-mapping worker only to ground
the module testing.md files and are not evidence for this change.

<!-- Completed 2026-11-22 before approval. -->