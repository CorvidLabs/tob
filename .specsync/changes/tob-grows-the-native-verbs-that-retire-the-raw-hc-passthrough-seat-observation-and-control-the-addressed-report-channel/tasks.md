---
change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
artifact: tasks
---

# Tasks

- [x] Session `2026-12-16-q-14-2-native-verbs` active with TOB-15/TOB-10/
      TOB-12 bound; repo AGENTS.md + inventory read; `chough next` run before
      the first edit.
- [x] First slice implemented on `feat/tob-native-verbs` (commit 5202e95):
      seat verbs, addressed send, task family, agents --json/--all, XP hooks.
- [x] REVIEW-q142 findings fixed in place: F1 session-scoped writer hold +
      concurrent-bg test, F3 task-rm pay, F4 idle→done, F5 plain not_found
      refusals, F6 trailing newlines, F7 --json encode honesty, F8 the named
      test gaps.
- [x] Tests: NativeVerbsTests 40 tests green (was 29); red checks showed the
      F4 tests fail without the mapping; full suite 895 tests, 0 failures;
      `fledge run lint` clean.
- [x] This change created and scoped to the 13 declared paths; interview
      answered; `deltas/core.md` written (REQ-core-63/64 added, REQ-core-56/62
      modified — original sentences preserved verbatim); case file added;
      core spec `files:` ownership extended (fix-19 precedent); changelog
      entry carried.
- [x] `chough checkpoint --native-change` binds the change to the session;
      ready check run.
- [ ] Human scope approval (Leif/orchestrator — NOT this session; a worker
      never records it).
- [ ] `specsync check --commit` after approval; verification + review gates;
      commit/ship on the human's yes.