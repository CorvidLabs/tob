---
change: tob-harness-run-on-a-herdr-template-launch-when-the-launched-terminal-is-blocked-on-pi-s-trust-project-folder
artifact: research
---

# Research

- Live trace (t1r9): `tob harness run` printed "t1r9 is blocked (permission);
  typing would answer its dialog" - the harness surfaced blocked but the task
  was already consumed by the dialog answer; the worker then reported "What's
  your goal?" (no task delivered).
- HerdrHarness.spawn passes the task as hc run's positional argument; the
  dialog consumes the first turn instead. hc exit 9 = blocked.
- The rune path pins body-then-task ordering (RuneHarnessTests.
  testRealPtyTemplateLaunchDeliversBodyThenTask); herdr has no such pin.
