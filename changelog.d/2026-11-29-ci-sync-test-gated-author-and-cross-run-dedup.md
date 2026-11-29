# Changelog — ci-sync: test-gated author pay, roster-validated author, cross-run dedup

- **Changed**: `tob ledger ci-sync` now pays the authoring seat only for a green run whose delivered work added tests — the run's changed files are read through the `gh` CLI (`gh api repos/<repo>/pulls?head=<sha>` then `gh pr view <n> --repo <repo> --json files`) and a run with no test additions, or an unreadable changed-files shape, renders an honest `n/a` line and records no row.
- **Changed**: the `--author <seat>` value is validated against the configured seats roster; an unknown name runs the sync, prints an honest stderr refusal and records nothing.
- **Changed**: the per-run dedup consults the ledger itself (not only the in-run `seen` set), so running `tob ledger ci-sync` twice appends no duplicate row per (beneficiary, kind, work item).

Refs: ci-sync-test-gated-author-and-cross-run-dedup.