---
change: tob-harness-run-on-a-herdr-template-launch-when-the-launched-terminal-is-blocked-on-pi-s-trust-project-folder
artifact: testing
---

# Testing

- Fake-hc tests: blocked launch exits 9 with the cwd named; herdr delivery
  order is body-then-task.
- Full swift test suite green; lint clean.
- Real-path check: a fresh clone under /tmp launches through tob harness run
  and the worker's first turn contains the task.
