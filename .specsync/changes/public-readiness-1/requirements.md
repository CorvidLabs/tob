# Requirements

1. TobKit SHALL resolve chough/specsync/hc via env override, PATH, then
   conventional install locations — no machine-specific absolute paths.
2. `tob projects`/`tob status` SHALL discover projects by scanning (bounded,
   marker-based), not a hardcoded personal list; `--root` SHALL be honored.
3. Package.swift and the README clone line SHALL use HTTPS URLs (Leif's
   2026-11-27 exception to the SSH rule).
4. REQ-ci-1 (specs/ci): pull_request jobs on ephemeral hosted runners; release
   on hosted with SHA-256 checksums published; actions pinned; no
   pull_request_target/workflow_run; credentials not persisted.
5. scripts/install.sh SHALL verify the published checksum, refuse Intel with a
   build-from-source message.
6. README SHALL speak to a stranger (works-standalone vs needs-stack split);
   the command table SHALL match real subcommands.
7. LICENSE SHALL be MIT (Leif's pick). hi/tob.md SHALL carry the intent
   amendment as an appended annotation.
