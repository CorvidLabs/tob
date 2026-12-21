---
change: reconcile-q21-dogfood-with-main-for-0-8-0
artifact: testing
---

# Testing

- Full suite: `swift test` exits 0 on the reconciled tree (existing pins cover the q-21 fixes: seat-list override, up-status wording, vault init, daemon-status columns, README rows; TC-core-version-single-constant covers the 0.8.0 bump).
- Reconcile pins: `git merge-base --is-ancestor origin/main HEAD` exits 0; `grep -c '"flint'`-style surface checks: no `tob hc` in help output.
- README pin: the seat-shape section names `runtime`, `model`, `provider`, `harness` (REQ-core-25).
- Live smoke on the installed 0.8.0 binary: `tob --version`, `tob agent status`, `tob quest list`, `tob providers test omlx`.