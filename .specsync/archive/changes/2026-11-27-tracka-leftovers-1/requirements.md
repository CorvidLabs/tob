# Requirements

- REQ-core-5 (doctor): default root = current working directory, `-r/--root`
  overrides; unchanged fail-fast and availability behavior.
- REQ-core-10 (canonical paths): the bounded marker scan (depth cap 4, entry
  cap 2000, stderr truncation line) is one shared contract used by both
  `tob projects` and `tob status`.
- CI (installer): `scripts/install.sh` uses `mktemp -d` + trap, never a fixed
  `/tmp` path.
- CI (workflow header): ci.yml's header states both REQ-ci-1 phases honestly.
- Hygiene: no `/Users/tob` in Sources/ comments; HTTPS-only dependency URLs
  in docs; machine-neutral Package.swift header and README Herdr Core row.
