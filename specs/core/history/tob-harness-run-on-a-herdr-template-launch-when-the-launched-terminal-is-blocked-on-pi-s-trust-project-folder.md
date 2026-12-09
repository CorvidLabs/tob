---
change: "tob-harness-run-on-a-herdr-template-launch-when-the-launched-terminal-is-blocked-on-pi-s-trust-project-folder"
date: 2026-12-09
---

Tob harness run on a herdr template launch: when the launched terminal is blocked on pi's Trust-project-folder permission dialog the run must fail fast with an honest message naming the cwd (instead of leaving the seat blocked with the task undelivered), and the task must be delivered as the first user message once the dialog is answered — live-found on the bench-kit worker dispatch (t1r9, Qwen3-Coder-Next-80B): the worker answered the trust dialog itself and never received the task
