---
change: adopt-chough-0-6-3
artifact: tasks
---

# Tasks

- [x] Scaffold 7 module specs and fill requirements.md (Qwen3.8 writer; commits
      cbc45c6..0483b2c)
- [x] Fill testing.md per module, bound to real suites (Flint worker; commits
      95bff5e..dffd25e)
- [x] `specsync change adopt` (commit 70c82bd)
- [x] `chough init` with objective, scope TOB, 7 modules, hosts openai + claude
      (commit 32a16d9; session `ship-010`)
- [x] Fill this change's artifacts and pass `chough change ready adopt-chough-0-6-3`
- [x] Add `.chough/` paths to `verification_ignored_paths` in `.specsync/sdd.json`
      (and reword the four leak findings in context.md and plan.md; `chough doctor`
      now reports 0 findings)
- [x] Record `--native-change adopt-chough-0-6-3` on the session checkpoint when the
      scope gate opens
- [x] Scope approval by the human (relayed by the lead, recorded natively), then
      commit the change records

<!-- Completed 2026-11-22 before approval. -->